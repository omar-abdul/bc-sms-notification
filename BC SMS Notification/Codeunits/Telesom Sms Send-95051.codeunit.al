namespace BCSmSNotification;

using System.Reflection;
using System.Security.Encryption;

codeunit 95051 "Telesom Sms Send"
{
    trigger OnRun()
    begin
        ProcessSMSQueue();
    end;

    procedure RetrySMS(var SMSMessage: Record "SMS Message")
    var
        SmsSetup: Record "SMS Setup";
        Response: Text;
        JsonObject: JsonObject;
        JsonToken: JsonToken;
        StatusText: Text;
        ErrorMessage: Text;
        SmsURL: Text;
        SmsHeaders: Dictionary of [Text, Text];

    begin

        SmsSetup.Get();
        SmsURL := SmsSetup."Telesom API URL";
        // SmsHeaders.Add('Authorization', 'Bearer ' + SmsSetup."Golis SMS API Token");


        if (SMSMessage.Status = SMSMessage.Status::Failed) and (SMSMessage."Retry Count" < SmsSetup."Max Retry Attempts") then begin
            Response := SendPostRequest(BuildSMSBody(SMSMessage), SmsURL);

            // Parse response and update table
            if JsonObject.ReadFrom(Response) then begin
                if JsonObject.Get('status', JsonToken) then begin
                    StatusText := JsonToken.AsValue().AsText();
                    if StatusText = 'success' then begin
                        SMSMessage.Status := SMSMessage.Status::Sent;
                        SMSMessage."Sent Date" := Today();
                        SMSMessage."Error Message" := '';
                        LogSMSResult(SMSMessage, true, '');
                    end else begin
                        SMSMessage.Status := SMSMessage.Status::Failed;
                        if JsonObject.Get('msg', JsonToken) then
                            ErrorMessage := JsonToken.AsValue().AsText();
                        SMSMessage."Error Message" := ErrorMessage;
                        SMSMessage."Retry Count" := SMSMessage."Retry Count" + 1;
                        LogSMSResult(SMSMessage, false, ErrorMessage);
                    end;
                    SMSMessage.Modify();
                end;
            end;
        end else begin
            SMSMessage.Status := SMSMessage.Status::Failed;
            SMSMessage."Error Message" := 'Max retry attempts reached';
            SMSMessage."Retry Count" := SmsSetup."Max Retry Attempts";
            LogSMSResult(SMSMessage, false, SMSMessage."Error Message");
            SMSMessage.Modify();
        end;
    end;

    var




    procedure SendPostRequest(body: Text; URL: Text) ResponseText: Text
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        RequestHeaders: HttpHeaders;
        ResponseMessage: HttpResponseMessage;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        ErrorMessage: Text;
        Timeout: Duration;
        IsSuccessful: Boolean;
    begin
        if URL = '' then
            exit('{"status":"error","msg":"API URL is empty"}');

        Timeout := 30000; // Set explicit timeout (e.g., 30s)
        Client.Timeout(Timeout);

        Content.WriteFrom(body);
        Content.GetHeaders(ContentHeaders);

        // Clean existing headers
        if ContentHeaders.Contains('Content-Type') then
            ContentHeaders.Remove('Content-Type');

        // Correctly combine Type and Charset
        ContentHeaders.Add('Content-Type', 'application/x-www-form-urlencoded; charset=utf-8');

        RequestMessage.GetHeaders(RequestHeaders);
        // Use try/add logic to prevent errors if headers exist by default
        if not RequestHeaders.Contains('Accept') then
            RequestHeaders.Add('Accept', 'application/json');
        if not RequestHeaders.Contains('Connection') then
            RequestHeaders.Add('Connection', 'Keep-alive');

        RequestMessage.Content(Content);
        RequestMessage.SetRequestUri(URL);
        RequestMessage.Method('POST');

        IsSuccessful := Client.Send(RequestMessage, ResponseMessage);

        if not IsSuccessful then begin
            ErrorMessage := GetLastErrorText();
            if ErrorMessage = '' then
                ErrorMessage := 'Blocked by Business Central';
            exit(StrSubstNo('{"status":"error","msg":"%1"}', ErrorMessage));
        end;

        if not ResponseMessage.IsSuccessStatusCode() then begin
            // Read response body even on error to see API specific error messages
            ResponseMessage.Content().ReadAs(ResponseText);
            exit(StrSubstNo('{"status":"error","msg":"Failed. Status: %1 %2. Details: %3"}',
                 ResponseMessage.HttpStatusCode(),
                 ResponseMessage.ReasonPhrase(),
                 ResponseText));
        end;

        ResponseMessage.Content().ReadAs(ResponseText);
        exit(ResponseText);
    end;

    local procedure ProcessSMSQueue()
    var
        SMSMessage: Record "SMS Message";
        Response: Text;
        JsonObject: JsonObject;
        JsonToken: JsonToken;
        StatusText: Text;
        ErrorMessage: Text;
        SmsURL: Text;
        SmsHeaders: Dictionary of [Text, Text];
        SmsSetup: Record "SMS Setup";
        Delay: Integer;
        RecordsProcessed: Integer;
    begin
        SmsSetup.Get();
        SmsURL := SmsSetup."Telesom API URL";
        // SmsHeaders.Add('Authorization', 'Bearer ' + SmsSetup."Golis SMS API Token");
        Delay := 2000;
        SMSMessage.SetFilter(Status, '%1|%2', SMSMessage.Status::Pending, SMSMessage.Status::Failed);
        SMSMessage.SetFilter("Retry Count", '<%1', SmsSetup."Max Retry Attempts");
        RecordsProcessed := 0;

        if SMSMessage.FindSet(true) then
            repeat

                Response := SendPostRequest(BuildSMSBody(SMSMessage), SmsURL);

                // Parse response and update table
                if JsonObject.ReadFrom(Response) then begin
                    if JsonObject.Get('status', JsonToken) then begin
                        StatusText := JsonToken.AsValue().AsText();
                        if StatusText = 'success' then begin
                            SMSMessage.Status := SMSMessage.Status::Sent;
                            SMSMessage."Sent Date" := Today();
                            SMSMessage."Error Message" := '';
                            SMSMessage."Retry Count" := 0;
                            LogSMSResult(SMSMessage, true, '');
                        end else begin
                            SMSMessage.Status := SMSMessage.Status::Failed;
                            if JsonObject.Get('msg', JsonToken) then
                                ErrorMessage := JsonToken.AsValue().AsText();
                            SMSMessage."Error Message" := ErrorMessage;
                            SMSMessage."Retry Count" := SMSMessage."Retry Count" + 1;
                            LogSMSResult(SMSMessage, false, ErrorMessage);
                        end;

                    end;
                end;
                SMSMessage.Modify();
                Commit();
                Sleep(Delay);
                RecordsProcessed := RecordsProcessed + 1;
                if RecordsProcessed >= 100 then exit;
            until SMSMessage.Next() = 0;
    end;

    procedure BuildSMSBody(SMSMessage: Record "SMS Message"): Text
    var
        SmsBody: Text;
        SmsSetup: Record "SMS Setup";
        CryptographyMgmt: Codeunit "Cryptography Management";
        HashAlgorithm: Option MD5,SHA1,SHA256,SHA384,SHA512;
        CombinedString: Text;
        NewPhoneNo: Text;
        TypeHelper: Codeunit "Type Helper";
        EncodedMessage: Text;

        FormattedDate: Text;
        HashValue: Text;
    begin
        SmsSetup.Get();

        // 1. Prepare Data




        if SMSMessage."Tel No.".StartsWith('252') then
            NewPhoneNo := '0' + CopyStr(SMSMessage."Tel No.", 4)
        else
            NewPhoneNo := SMSMessage."Tel No.";



        // 2. Format Date Strictly as dd/MM/yyyy
        // Do NOT rely on Format(..., 0, 2). Force the structure.
        FormattedDate := Format(Today(), 0, '<Day,2>/<Month,2>/<Year4>');

        // 3. Build Hash String
        // FIXED: Added the missing '|' before the key
        CombinedString :=
            SmsSetup."Telesom Username" + '|' +
            SmsSetup."Telesom Password" + '|' +
            NewPhoneNo + '|' +
            SMSMessage.Message + '|' +
            SmsSetup."Telesom Sender ID" + '|' +
            FormattedDate + '|' +  // <--- The missing pipe was here
            SmsSetup."Telesom Key";

        // 4. Generate Hash
        HashValue := UpperCase(CryptographyMgmt.GenerateHash(CombinedString, HashAlgorithm::MD5));



        // 5. Build Final Body
        SmsBody :=
       'from=' + TypeHelper.UriEscapeDataString(SmsSetup."Telesom Sender ID") +
       '&to=' + TypeHelper.UriEscapeDataString(NewPhoneNo) +
       '&msg=' + TypeHelper.UriEscapeDataString(SMSMessage.Message) +
       '&key=' + HashValue;


        exit(SmsBody);
    end;

    local procedure LogSMSResult(SMSMessage: Record "SMS Message"; Success: Boolean; ErrorMessage: Text)
    var
        SMSLog: Record "SMS Log";
    begin
        SMSLog.Init();
        SMSLog."Customer No." := SMSMessage."Customer No.";
        SMSLog."Tel No." := SMSMessage."Tel No.";
        SMSLog.Message := SMSMessage.Message;
        if Success then
            SMSLog.Status := SMSLog.Status::Success
        else
            SMSLog.Status := SMSLog.Status::Failed;
        SMSLog."Error Message" := ErrorMessage;
        SMSLog."Date Time" := CurrentDateTime;
        SMSLog."Retry Count" := SMSMessage."Retry Count";
        SMSLog.Insert();
    end;
}