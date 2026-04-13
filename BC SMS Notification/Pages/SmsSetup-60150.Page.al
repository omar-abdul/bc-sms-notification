namespace BCSmSNotification;

page 95040 "SMS Setup"
{
    PageType = Card;
    ApplicationArea = Basic, Suite;
    UsageCategory = Tasks;
    SourceTable = "SMS Setup";
    DeleteAllowed = false;
    InsertAllowed = false;
    ModifyAllowed = true;


    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Max Retry Attempts"; Rec."Max Retry Attempts")
                {
                }
                field("Default Provider"; Rec."Default Provider")
                {
                }
                field("SMS Enabled on Sales"; Rec."SMS Enabled on Sales")
                {
                }
            }
            group("Golis SMS API")
            {
                field("Code"; Rec."Primary Key")
                {
                    Caption = 'Code';
                    Editable = false;
                    Visible = false;

                }



                field("Golis SMS API Token"; Rec."Golis SMS API Token")
                {
                }
                field("Default Sender ID"; Rec."Default Sender ID")
                {
                }
                field("Golis API URL"; Rec."Golis API URL")
                {
                }

            }
            group("Telesom SMS API")
            {
                field("Telesom Username"; Rec."Telesom Username")
                {
                }
                field("Telesom Password"; Rec."Telesom Password")
                {
                }
                field("Telesom API URL"; Rec."Telesom API URL")
                {
                }
                field("Telesom Key"; Rec."Telesom Key")
                {
                }
                field("Telesom Sender ID"; Rec."Telesom Sender ID")
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        SMSSetup: Record "SMS Setup";
    begin
        if not SMSSetup.Get() then
            SMSSetup.Insert(true);
    end;



}