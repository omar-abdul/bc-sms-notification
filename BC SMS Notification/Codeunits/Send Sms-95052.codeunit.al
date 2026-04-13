namespace BCSmSNotification;


codeunit 95052 "Send Sms"
{
    trigger OnRun()
    begin
        SendSMS();
    end;

    procedure SendSMS()
    var
        SmsSetup: Record "SMS Setup";
        GolisSMSSend: Codeunit "Golis SMS Send";
        TelesomSMSSend: Codeunit "Telesom SMS Send";
    begin
        SmsSetup.Get();
        // Procedure logic here
        if SmsSetup."Default Provider" = SmsSetup."Default Provider"::Golis then
            GolisSMSSend.Run()
        else
            TelesomSMSSend.Run();
    end;

    procedure RetrySMS(SMSMessage: Record "SMS Message")
    var
        SmsSetup: Record "SMS Setup";
        GolisSMSSend: Codeunit "Golis SMS Send";
        TelesomSMSSend: Codeunit "Telesom SMS Send";
    begin
        SmsSetup.Get();
        if SmsSetup."Default Provider" = SmsSetup."Default Provider"::Golis then
            GolisSMSSend.RetrySMS(SMSMessage)
        else
            TelesomSMSSend.RetrySMS(SMSMessage);
    end;
}