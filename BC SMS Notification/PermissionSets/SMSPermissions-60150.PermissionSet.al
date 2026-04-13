namespace BCSmSNotification;


permissionset 95040 "SMS Permissions"
{
    Assignable = true;
    Permissions =
        TableData "Sms Message" = RIMD,
        TableData "Sms Setup" = RIMD,
        TableData "Sms Log" = RIMD;
}