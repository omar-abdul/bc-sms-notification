namespace BCSmSNotification;


table 95041 "SMS Message"
{
    DataClassification = AccountData;

    fields
    {
        field(10; EntryNo; Integer)
        {
            DataClassification = SystemMetadata;
            AutoIncrement = true;
        }
        field(20; "Customer No."; Code[20])
        {
            DataClassification = OrganizationIdentifiableInformation;
        }
        field(30; "Message"; Text[250])
        {
            DataClassification = AccountData;
        }
        field(40; "Tel No."; Text[20])
        {
            DataClassification = CustomerContent;
        }
        field(50; "Status"; Option)
        {
            DataClassification = SystemMetadata;
            OptionMembers = "Pending","Sent","Failed";
        }
        field(60; "Error Message"; Text[250])
        {
            DataClassification = OrganizationIdentifiableInformation;
        }
        field(70; "Sent Date"; Date)
        {
            DataClassification = SystemMetadata;
        }
        field(80; "Created By"; Code[50])
        {
            DataClassification = EndUserIdentifiableInformation;
        }
        field(90; "Retry Count"; Integer)
        {
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; EntryNo)
        {
            Clustered = true;
        }
    }

    fieldgroups
    {
        fieldgroup(Brick; "Customer No.", Message, Status, "Sent Date")
        {
        }
        fieldgroup(DropDown; "Customer No.", Message, Status, "Sent Date")
        {
        }
    }

    var
        myInt: Integer;

    trigger OnInsert()
    begin

    end;

    trigger OnModify()
    begin

    end;

    trigger OnDelete()
    begin

    end;

    trigger OnRename()
    begin

    end;

}