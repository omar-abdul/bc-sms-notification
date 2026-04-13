namespace BCSmSNotification;

page 95043 "SMS Log Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "SMS Log";
    Caption = 'SMS Log';
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field("Customer No."; Rec."Customer No.")
                {
                    ApplicationArea = All;
                }
                field("Tel No."; Rec."Tel No.")
                {
                    ApplicationArea = All;
                }
                field("Message"; Rec."Message")
                {
                    ApplicationArea = All;
                }
                field("Status"; Rec."Status")
                {
                    ApplicationArea = All;
                }
                field("Error Message"; Rec."Error Message")
                {
                    ApplicationArea = All;
                }
                field("Date Time"; Rec."Date Time")
                {
                    ApplicationArea = All;
                }
                field("Retry Count"; Rec."Retry Count")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}