namespace BCSmSNotification;

page 95042 "SMS Log List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "SMS Log";
    Caption = 'SMS Log';
    CardPageId = "SMS Log Card";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(GroupName)
            {
                field("Entry No."; Rec."Entry No.")
                {
                }
                field("Customer No."; Rec."Customer No.")
                {
                }
                field("Tel No."; Rec."Tel No.")
                {
                }
                field("Message"; Rec."Message")
                {
                }
                field("Status"; Rec."Status")
                {
                }
                field("Error Message"; Rec."Error Message")
                {
                }
                field("Date Time"; Rec."Date Time")
                {
                }
                field("Retry Count"; Rec."Retry Count")
                {
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RetryFailed)
            {
                ApplicationArea = All;
                Image = Redo;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                Caption = 'Retry all Failed Messages';
                ToolTip = 'Retry all failed messages';
                Enabled = FailedMessagesAvailable;



                trigger OnAction()
                var
                    SMSMessage: Record "SMS Message";
                    SendSMS: Codeunit "Send SMS";

                begin
                    if SMSMessage.FindSet() then
                        repeat
                            if SMSMessage.Status = SMSMessage.Status::Failed then begin
                                SMSMessage.Status := SMSMessage.Status::Pending;
                                SMSMessage."Retry Count" := SMSMessage."Retry Count" + 1;
                                SMSMessage.Modify();
                            end;
                        until SMSMessage.Next() = 0;
                end;
            }
            action(ReinsertFailedMessages)
            {
                ApplicationArea = All;
                Image = Insert;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                Caption = 'Reinsert failed log messages';
                ToolTip = '';
            }
        }
    }
    var
        FailedMessagesAvailable: boolean;

    local procedure HasFailedMessages()
    var
        SMSMessage: Record "SMS Message";
    begin
        SMSMessage.SetRange(Status, SMSMessage.Status::Failed);
        FailedMessagesAvailable := not SMSMessage.IsEmpty;
    end;

    trigger OnOpenPage()
    begin
        HasFailedMessages();
    end;

    trigger OnAfterGetRecord()
    begin
        HasFailedMessages();
    end;
}