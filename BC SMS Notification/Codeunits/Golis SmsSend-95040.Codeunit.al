namespace BCSmSNotification;


codeunit 95040 "Golis SMS Send"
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
        SmsURL := SmsSetup."Golis API URL";
        SmsHeaders.Add('Authorization', 'Bearer ' + SmsSetup."Golis SMS API Token");


        if (SMSMessage.Status = SMSMessage.Status::Failed) and (SMSMessage."Retry Count" < SmsSetup."Max Retry Attempts") then begin
            Response := SendPostRequest(BuildSMSBody(SMSMessage), SmsURL, SmsHeaders);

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
                        if JsonObject.Get('message', JsonToken) then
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




    procedure SendPostRequest(body: Text; URL: Text; AdditionalHeaders: Dictionary of [Text, Text]) ResponseText: Text
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        RequestHeaders: HttpHeaders;
        ResponseMessage: HttpResponseMessage;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        HeaderKey: Text;
        JsonObject: JsonObject;
        JsonToken: JsonToken;
        StatusText: Text;
        ErrorMessage: Text;
        Timeout: Duration;
        HttpStatusCode: Integer;
        ReasonPhrase: Text;
        IsSuccessful: Boolean;
    begin
        // Validate URL
        if URL = '' then
            exit('{"status":"error","message":"API URL is empty"}');

        Timeout := 100000;

        Client.Timeout(Timeout);
        Content.GetHeaders(ContentHeaders);
        if ContentHeaders.Contains('Content-Type') then ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'application/json');
        Content.WriteFrom(body);

        RequestMessage.GetHeaders(RequestHeaders);
        if not RequestHeaders.Contains('Accept') then
            RequestHeaders.Add('Accept', 'application/json');

        if not RequestHeaders.Contains('Connection') then
            RequestHeaders.Add('Connection', 'Keep-alive');
        foreach HeaderKey in AdditionalHeaders.Keys do
            if not RequestHeaders.Contains(HeaderKey) then
                RequestHeaders.Add(HeaderKey, AdditionalHeaders.Get(HeaderKey));



        RequestMessage.Content(Content);
        RequestMessage.SetRequestUri(URL);
        RequestMessage.Method('POST');




        IsSuccessful := Client.Send(RequestMessage, ResponseMessage);
        if not IsSuccessful then begin

            ErrorMessage := GetLastErrorText();
            if ErrorMessage = '' then
                ErrorMessage := 'Blocked by Business Central';
            exit(StrSubstNo('{"status":"error","message":"%1"}', ErrorMessage));
        end;

        if not ResponseMessage.IsSuccessStatusCode() then begin
            HttpStatusCode := ResponseMessage.HttpStatusCode();
            ReasonPhrase := ResponseMessage.ReasonPhrase();
            exit(StrSubstNo('{"status":"error","message":"Failed to read response. Status: %1 %2"}', HttpStatusCode, ReasonPhrase));
        end;
        ResponseMessage.Content().ReadAs(ResponseText);
        Clear(Client);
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
        SmsURL := SmsSetup."Golis API URL";
        SmsHeaders.Add('Authorization', 'Bearer ' + SmsSetup."Golis SMS API Token");
        Delay := 2000;
        SMSMessage.SetFilter(Status, '%1|%2', SMSMessage.Status::Pending, SMSMessage.Status::Failed);
        SMSMessage.SetFilter("Retry Count", '<%1', SmsSetup."Max Retry Attempts");
        RecordsProcessed := 0;

        if SMSMessage.FindSet(true) then
            repeat

                Response := SendPostRequest(BuildSMSBody(SMSMessage), SmsURL, SmsHeaders);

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
                            if JsonObject.Get('message', JsonToken) then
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
    begin
        SmsSetup.Get();
        SmsBody := '{"message":"' + SMSMessage.Message + '","recipient":"' + SMSMessage."Tel No." + '","sender_id":"' + SmsSetup."Default Sender ID" + '","type":"plain"}';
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