namespace BCSmSNotification;

using Microsoft.Sales.Customer;

table 95042 "SMS Log"
{
    DataClassification = SystemMetadata;
    Caption = 'SMS Log';
    DrillDownPageId = "SMS Log List";
    LookupPageId = "SMS Log List";

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(10; "Customer No."; Code[20])
        {
            Caption = 'Customer No.';
            TableRelation = Customer;
        }
        field(20; "Tel No."; Text[20])
        {
            Caption = 'Tel No.';
        }
        field(30; "Message"; Text[250])
        {
            Caption = 'Message';
        }
        field(40; "Status"; Option)
        {
            Caption = 'Status';
            OptionCaption = 'Success,Failed';
            OptionMembers = Success,Failed;
        }
        field(50; "Error Message"; Text[250])
        {
            Caption = 'Error Message';
        }
        field(60; "Date Time"; DateTime)
        {
            Caption = 'Date Time';
        }
        field(70; "Retry Count"; Integer)
        {
            Caption = 'Retry Count';
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Customer; "Customer No.") { }
        key(DateTime; "Date Time") { }
    }
}