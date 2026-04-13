namespace BCSmSNotification;



table 95040 "SMS Setup"
{
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            InitValue = 'SETUP';


            trigger OnValidate()
            begin
                if xRec."Primary Key" <> '' then
                    Error('Setup record cannot be modified');
            end;
        }
        field(10; "Golis SMS API Token"; Text[100])
        {
            ExtendedDatatype = Masked;
        }
        field(20; "Default Sender ID"; Text[11]) { }
        field(30; "Golis API URL"; Text[100])
        {
            trigger OnValidate()
            begin
                if not IsValidUrl(Rec."Golis API URL") then
                    Error('Invalid API URL format. Please enter a valid URL starting with http:// or https://');
            end;
        }
        field(40; "Max Retry Attempts"; Integer) { InitValue = 3; }
        field(50; "Telesom Username"; Text[100]) { }
        field(60; "Telesom Password"; Text[100]) { ExtendedDatatype = Masked; }
        field(70; "Telesom API URL"; Text[100])
        {
            trigger OnValidate()
            begin
                if not IsValidUrl(Rec."Telesom API URL") then
                    Error('Invalid API URL format. Please enter a valid URL starting with http:// or https://');
            end;
        }
        field(75; "Telesom Sender ID"; Text[11]) { }
        field(80; "Telesom Key"; Text[100]) { ExtendedDatatype = Masked; }
        field(90; "Default Provider"; Option)
        {
            OptionMembers = "Golis","Telesom";
            OptionCaption = 'Golis,Telesom';
        }
        field(100; "SMS Enabled on Sales"; Boolean)
        {
            InitValue = false;
            DataClassification = SystemMetadata;
            Caption = 'Enable SMS on Customer Transactions';
        }

    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if "Primary Key" = '' then
            "Primary Key" := 'SETUP';
    end;

    local procedure IsValidUrl(Url: Text): Boolean
    var
        HttpUrl: Text;
        HttpsUrl: Text;
    begin
        if Url = '' then
            exit(false);

        // Convert to uppercase for case-insensitive comparison
        HttpUrl := UpperCase('http://');
        HttpsUrl := UpperCase('https://');
        Url := UpperCase(Url);

        // Check if URL starts with http:// or https://
        if not ((CopyStr(Url, 1, StrLen(HttpUrl)) = HttpUrl) or
                (CopyStr(Url, 1, StrLen(HttpsUrl)) = HttpsUrl)) then
            exit(false);

        // Check if URL contains at least one dot (for domain)
        if not Url.Contains('.') then
            exit(false);

        // Check if URL has at least one character after the last dot
        if not HasValidDomain(Url) then
            exit(false);

        exit(true);
    end;

    local procedure HasValidDomain(Url: Text): Boolean
    var
        LastDotPos: Integer;
    begin
        LastDotPos := Url.LastIndexOf('.');
        if LastDotPos = 0 then
            exit(false);

        // Check if there's at least one character after the last dot
        if LastDotPos >= StrLen(Url) then
            exit(false);

        exit(true);
    end;
}

