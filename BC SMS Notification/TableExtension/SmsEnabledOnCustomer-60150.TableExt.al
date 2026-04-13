namespace BCSmSNotification;

using Microsoft.Sales.Customer;

tableextension 95040 "Sms Enabled On Customer" extends "Customer"
{
    fields
    {

        field(60151; "Exclude from SMS"; Boolean)
        {
            DataClassification = CustomerContent;
            Caption = 'Exclude from SMS';
        }
    }

    keys
    {
        // Add changes to keys here
    }

    fieldgroups
    {
        // Add changes to field groups here
    }

    var
        myInt: Integer;
}