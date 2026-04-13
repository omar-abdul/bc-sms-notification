namespace BCSmSNotification;

using Microsoft.Finance.GeneralLedger.Posting;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Receivables;


codeunit 95041 "SMS Insert"
{


    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", 'OnAfterCustLedgEntryInsert', '', true, true)]
    procedure OnAfterCustLedgerEntryInsert(var DtldLedgEntryInserted: Boolean; var CustLedgerEntry: Record "Cust. Ledger Entry")
    var
        InvoiceMsgTxt: Label 'Dear Customer, you have been invoiced $%1. Ref: %2. Date: %3. Outstanding balance: $%4. For inquiries please contact us.';
        PaymentMsgTxt: Label 'Dear Customer, a payment of $%1 has been received. Date: %2. Outstanding balance: $%3. For inquiries please contact us.';
        CreditMemoMsgTxt: Label 'Dear Customer, a credit memo of $%1 has been applied. Ref: %2. Date: %3. Outstanding balance: $%4. For inquiries please contact us.';
        RefundMsgTxt: Label 'Dear Customer, a refund of $%1 has been processed. Date: %2. Outstanding balance: $%3. For inquiries please contact us.';
        CustomerRec: Record Customer;
        SmsSetup: Record "SMS Setup";
        PhoneNo: Text;
        MessageText: Text;
        Balance: Decimal;
        Amount: Decimal;
        PhoneNoList: List of [Text];
        AbsAmount: Decimal;
        PhoneNo1: Text;
        FormattedPhoneList: List of [Text];
        EmptyPhoneNoMessage: Label 'Failed to Insert SMS, Phone number is empty';
        UnknownDocumentTypeMessage: Label 'Failed to Insert SMS, Unknown document type';
        NoValidPhoneNumbersMessage: Label 'Failed to Insert SMS, No valid phone numbers found';
    begin
        if not DtldLedgEntryInserted then
            exit;

        SmsSetup.Get();
        if not SmsSetup."SMS Enabled on Sales" then
            exit;

        // 1. Get Customer and Basic Checks
        if not CustomerRec.Get(CustLedgerEntry."Customer No.") then
            exit;

        if CustomerRec."Exclude from SMS" then
            exit;

        CustLedgerEntry.CalcFields("Amount (LCY)");
        Amount := CustLedgerEntry."Amount (LCY)";
        AbsAmount := Abs(Amount);

        if Amount = 0 then
            exit;

        CustomerRec.CalcFields("Balance (LCY)");
        Balance := CustomerRec."Balance (LCY)";

        // 2. Phone Number Validation Logic
        if CustomerRec."Phone No." = '' then begin
            InsertSMSLogFailed(CustLedgerEntry."Customer No.", 'Failed to Insert SMS, Phone number is empty', '');
            exit;
        end;

        PhoneNo := CustomerRec."Phone No.".Trim();

        // Handle multiple numbers split by &
        if (PhoneNo.Contains('&')) then begin
            PhoneNoList := PhoneNo.Split('&');

        end
        else
            PhoneNoList.Add(PhoneNo);
        foreach PhoneNo1 in PhoneNoList do begin
            // Trim whitespace from split result
            PhoneNo1 := PhoneNo1.Trim();

            // Clean up prefixes
            if PhoneNo1.StartsWith('+') then
                PhoneNo1 := CopyStr(PhoneNo1, 2);
            if CopyStr(PhoneNo1, 1, 1) = '0' then
                PhoneNo1 := CopyStr(PhoneNo1, 2);

            // Validate Length and Add Country Code
            if (CopyStr(PhoneNo1, 1, 2) in ['61', '63', '90']) and (StrLen(PhoneNo1) = 9) then begin
                PhoneNo1 := '252' + PhoneNo1;
            end
            else if (CopyStr(PhoneNo1, 1, 3) = '252') and (StrLen(PhoneNo1) = 12) then begin
                // PhoneNo is already correct
            end
            else begin
                // Log invalid number and continue with next number
                InsertSMSLogFailed(CustLedgerEntry."Customer No.", EmptyPhoneNoMessage, PhoneNo1);
                continue;
            end;

            FormattedPhoneList.Add(PhoneNo1);
        end;


        // 3. Generate Message based on Document Type
        case CustLedgerEntry."Document Type" of
            CustLedgerEntry."Document Type"::Invoice:
                MessageText := StrSubstNo(InvoiceMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Document No.", CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));

            CustLedgerEntry."Document Type"::Payment:
                MessageText := StrSubstNo(PaymentMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));

            CustLedgerEntry."Document Type"::"Credit Memo":
                MessageText := StrSubstNo(CreditMemoMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Document No.", CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));

            CustLedgerEntry."Document Type"::"Refund":
                MessageText := StrSubstNo(RefundMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));
            CustLedgerEntry."Document Type"::" ":
                begin
                    if (Amount < 0) then begin
                        MessageText := StrSubstNo(PaymentMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));
                    end else if (Amount > 0) then begin
                        MessageText := StrSubstNo(RefundMsgTxt, Format(AbsAmount, 0, '<Precision,2:2><Standard Format,0>'), CustLedgerEntry."Posting Date", Format(Balance, 0, '<Precision,2:2><Standard Format,0>'));
                    end;
                end;

            else
                InsertSMSLogFailed(CustLedgerEntry."Customer No.", UnknownDocumentTypeMessage, '');
                exit; // Unknown document type
        end;

        // 4. Insert Record (only if we have valid phone numbers)
        if FormattedPhoneList.Count() > 0 then begin

            foreach PhoneNo1 in FormattedPhoneList do begin
                InsertSMS(CustLedgerEntry."Customer No.", MessageText, PhoneNo1);
            end;

        end
        else
            InsertSMSLogFailed(CustLedgerEntry."Customer No.", NoValidPhoneNumbersMessage, CustomerRec."Phone No.");
    end;

    procedure InsertSMS(CustomerCode: Code[20]; Message: Text; TelNo: Text)
    var
        SMSMessage: Record "SMS Message";
    begin
        SMSMessage.Init();
        SMSMessage."Customer No." := CustomerCode;
        SMSMessage.Message := CopyStr(Message, 1, MaxStrLen(SMSMessage.Message)); // Safety truncate
        SMSMessage."Tel No." := TelNo;
        SMSMessage.Status := SMSMessage.Status::Pending;
        SMSMessage."Created By" := UserId();
        SMSMessage."Retry Count" := 0;
        SMSMessage.Insert();
    end;

    local procedure InsertSMSLogFailed(CustomerCode: Code[20]; Message: Text; TelNo: Text)
    var
        SMSLog: Record "SMS Log";
    begin
        SMSLog.Init();
        SMSLog."Customer No." := CustomerCode;
        SMSLog.Message := CopyStr(Message, 1, MaxStrLen(SMSLog.Message)); // Safety truncate
        SMSLog."Tel No." := TelNo;
        SMSLog.Status := SMSLog.Status::Failed;
        SMSLog."Error Message" := CopyStr(Message, 1, MaxStrLen(SMSLog."Error Message"));
        SMSLog."Date Time" := CurrentDateTime;
        SMSLog."Retry Count" := 0;
        SMSLog.Insert();
    end;
}