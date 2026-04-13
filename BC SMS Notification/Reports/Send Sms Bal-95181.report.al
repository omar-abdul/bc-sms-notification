namespace BCSmSNotification;

using BCSmSNotification;
using Microsoft.Sales.Customer;

report 95181 "Send Sms Bal"
{
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    ProcessingOnly = true;
    Caption = 'Send Sms Balance';
    AccessByPermission = tabledata "SMS Setup" = I;


    dataset
    {
        dataitem(Customer; Customer)
        {
            RequestFilterFields = "No.";
            CalcFields = "Balance (LCY)";
            column(No_Customer; "No.")
            {
            }
            column(Name_Customer; Name)
            {

            }
            column(PhoneNo_Customer; "Phone No.")
            {
            }
            trigger OnPreDataItem()
            begin
                SetFilter("Balance (LCY)", '>%1', 10);
                SetFilter("Phone No.", '<>%1', '');
            end;

            trigger OnAfterGetRecord()
            var
                Balance: Decimal;
                PhoneNoList: List of [Text];
                Day: Integer;
                Month: Text;
                Year: Integer;

            begin
                SmsSetup.Get();
                Clear(PhoneNo);
                Clear(Headers);
                Clear(Balance);
                Clear(PhoneNoList);



                if "Phone No." <> '' then begin
                    // Start with the original phone number
                    PhoneNo := "Phone No.".Trim();

                    if (PhoneNo.Contains('&') and (StrLen(PhoneNo) > 9)) then begin
                        PhoneNoList := PhoneNo.Split('&');
                        PhoneNo := PhoneNoList.Get(1).Trim();
                    end;


                    // Remove any leading '+' if present
                    if PhoneNo.StartsWith('+') then
                        PhoneNo := CopyStr(PhoneNo, 2);

                    // Remove any leading '0' if present
                    if CopyStr(PhoneNo, 1, 1) = '0' then
                        PhoneNo := CopyStr(PhoneNo, 2);

                    // Check if the number starts with valid prefixes and has correct length
                    if (CopyStr(PhoneNo, 1, 2) in ['61', '63', '90']) and (StrLen(PhoneNo) = 9) then begin
                        PhoneNo := '252' + PhoneNo;
                    end
                    else if (CopyStr(PhoneNo, 1, 3) = '252') and (StrLen(PhoneNo) = 12) then begin
                        // PhoneNo is already correct, no change needed
                    end
                    else
                        CurrReport.Skip();

                end;

                Balance := Customer."Balance (LCY)";
                Day := Date2DMY(DateToSend, 1);
                Month := Format(DateToSend, 0, '<Month Text>');
                Year := Date2DMY(DateToSend, 3);
                MessageText := StrSubstNo(SmsContentTxt, Balance, Day, Month, Year);
                Headers.Add('Authorization', 'Bearer ' + SmsSetup."Golis SMS API Token");
                SmsBody := '{"message":"' + MessageText + '","recipient":"' + PhoneNo + '","sender_id":"' + SmsSetup."Default Sender ID" + '","type":"plain"}';

                SmsInsert.InsertSMS(Customer."No.", MessageText, PhoneNo);
            end;
        }

    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                group(Options)
                {
                    Caption = 'Insert Date for SMS';
                    field(DateToSend; DateToSend)
                    {
                        ApplicationArea = All;
                        Caption = 'Date to Send';
                        ToolTip = 'Specifies the date for the SMS to be sent.';
                    }
                }
            }
        }
    }
    var


        SmsSetup: Record "SMS Setup";
        SmsContentTxt: Label 'Dear Customer, this is a reminder that your outstanding balance of $%1 is due before the %2nd of %3 %4. Thank you for your business. Please contact us for any inquiries.';
        Headers: Dictionary of [Text, Text];
        Response: Text;
        JsonObject: JsonObject;
        JsonToken: JsonToken;
        MessageText: Text;
        StatusText: Text;
        ErrorMessage: Text;
        SmsBody: Text;
        PhoneNo: Text;
        SmsInsert: Codeunit "SMS Insert";
        DateToSend: Date;



}