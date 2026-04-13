namespace BCSmSNotification;

using Microsoft.Sales.Customer;

pageextension 95040 "Sms Enabled On Customer" extends "Customer Card"
{
    layout
    {
        addafter("Phone No.")
        {
            field("Exclude from SMS"; Rec."Exclude from SMS")
            {
                ApplicationArea = All;
                ToolTip = 'Exclude the customer from SMS notifications.';
            }
        }
    }
}