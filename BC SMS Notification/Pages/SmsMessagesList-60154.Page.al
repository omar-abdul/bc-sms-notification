
namespace BCSmSNotification;
page 95044 "Sms Messages List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "SMS Message";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(GroupName)
            {
                field("No."; Rec.EntryNo)
                {
                    Caption = 'Entry No.';
                }
                field("Customer No."; Rec."Customer No.")
                {
                }
                field("Phone No."; Rec."Tel No.")
                {
                }
                field("Message Text"; Rec.Message)
                {
                }
                field("Status"; Rec.Status)
                {
                }
                field("Created At"; Rec.SystemCreatedAt)
                {
                }
                field("Sent At"; Rec.SystemModifiedAt)
                {
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            //     action("Delete Selected")
            //     {
            //         ApplicationArea = All;
            //         Image = Delete;
            //         Promoted = true;
            //         PromotedCategory = Process;
            //         PromotedIsBig = true;
            //         ToolTip = 'Delete selected SMS messages';

            //         trigger OnAction()
            //         var
            //             SMSMessage: Record "SMS Message";
            //             ConfirmDeleteQst: Label 'Are you sure you want to delete the selected SMS messages?';
            //         begin
            //             if not Confirm(ConfirmDeleteQst) then
            //                 exit;

            //             CurrPage.SetSelectionFilter(SMSMessage);
            //             if SMSMessage.FindSet() then
            //                 repeat
            //                     SMSMessage.Delete();
            //                 until SMSMessage.Next() = 0;
            //         end;
            //     }
            action(RetryFailed)
            {
                ApplicationArea = All;
                Image = Redo;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                Caption = 'Retry all Failed Messages';
                ToolTip = 'Retry all failed messages';
                trigger OnAction()
                var
                    SmsMessage: Record "SMS Message";
                begin
                    CurrPage.SetSelectionFilter(SmsMessage);
                    if SmsMessage.FindSet() then
                        repeat begin
                            if SmsMessage.Status = SmsMessage.Status::Failed then begin
                                SmsMessage.Status := SmsMessage.Status::Pending;
                                SmsMessage."Retry Count" := 0;
                                SmsMessage.Modify();
                            end
                        end;
                        until SmsMessage.Next() = 0;
                end;
            }
        }
    }

    var
        myInt: Integer;
}