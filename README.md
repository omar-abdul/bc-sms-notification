# bc-sms-notification

A Business Central AL extension that automatically sends SMS messages to customers when transactions are posted. Supports multiple SMS providers, a configurable retry queue, and a full message log — all manageable from within Business Central.

---

## What It Does

When a sales transaction is posted in Business Central — an invoice, payment, credit memo, or refund — this extension intercepts the posting event and queues an SMS to the customer's phone number. A background job processes the queue and delivers the message through your configured SMS provider.

Customers who can't be reached (invalid number, delivery failure) are logged with an error and retried automatically up to a configurable limit.

---

## Features

- **Auto-SMS on posting** — hooks into `OnAfterCustLedgerEntryInsert` to trigger on Invoice, Payment, Credit Memo, and Refund document types
- **Multi-provider support** — switch between Golis and Telesom from the setup page; no code changes required
- **Retry queue** — failed messages are retried up to a configurable maximum; each attempt increments a retry counter
- **Message log** — every send attempt (success or failure) is written to the SMS Log table with timestamp, status, and error detail
- **Balance reminder report** — a dedicated report to bulk-send outstanding balance reminders to customers with a balance above a threshold
- **Per-customer opt-out** — an *Exclude from SMS* flag on the Customer Card lets you suppress notifications for specific accounts
- **Multi-number support** — customers with multiple phone numbers (separated by `&`) receive the message on all valid numbers
- **Phone number normalisation** — strips leading `0` or `+`, validates prefixes, and prepends the `252` country code automatically
- **Setup page** — manages all provider credentials, sender IDs, and global toggles from a single BC page; credentials are masked

---

## Architecture

```
Transaction Posted
       │
       ▼
 SMS Insert (Codeunit 95041)
 OnAfterCustLedgerEntryInsert
       │
       ├─ Customer excluded? ──────────────────► Skip
       ├─ SMS disabled in setup? ─────────────► Skip
       ├─ No phone number? ────────────────────► Log Failed
       │
       ▼
 Phone number normalised + validated
       │
       ▼
 Message text built from document type
 (Invoice / Payment / Credit Memo / Refund)
       │
       ▼
 SMS Message record inserted (Status: Pending)
       │
       ▼
 Send SMS (Codeunit 95052)  ◄── Run manually or via Job Queue
       │
       ├─ Provider = Golis   ──► Golis SMS Send (Codeunit 95040)
       │                         POST to Golis REST API (Bearer token)
       │
       └─ Provider = Telesom ──► Telesom SMS Send (Codeunit 95051)
                                 MD5-signed POST (form-encoded)
       │
       ▼
 Response parsed → Status updated (Sent / Failed)
       │
       ├─ Success ──► SMS Log (Status: Success)
       └─ Failure ──► SMS Log (Status: Failed) + Retry Count++
                      Retried on next run until Max Retry Attempts reached
```

---

## Object List

| Object Type | ID | Name |
|---|---|---|
| Table | 95040 | SMS Setup |
| Table | 95041 | SMS Message |
| Table | 95042 | SMS Log |
| Page | 95040 | SMS Setup |
| Page | 95042 | SMS Log List |
| Page | 95043 | SMS Log Card |
| Page | 95044 | SMS Messages List |
| Codeunit | 95040 | Golis SMS Send |
| Codeunit | 95041 | SMS Insert |
| Codeunit | 95051 | Telesom SMS Send |
| Codeunit | 95052 | Send SMS |
| Table Extension | 95040 | SMS Enabled on Customer |
| Page Extension | 95040 | SMS Enabled on Customer Card |
| Permission Set | 95040 | SMS Permissions |
| Report | 95181 | Send SMS Balance |

---

## SMS Providers

### Golis

Authenticates with a Bearer token. The request body is a JSON payload:

```json
{
  "message": "...",
  "recipient": "252XXXXXXXXX",
  "sender_id": "YOURID",
  "type": "plain"
}
```

A `"status": "success"` in the response marks the message as sent.

### Telesom

Uses an HMAC-MD5 signed request with form-encoded body. The hash is built from:

```
username|password|phone|message|sender_id|dd/MM/yyyy|key
```

The hash is uppercased and appended to the POST body as the `key` field.

---

## Setup

### 1. Install the extension

Publish and install the `.app` file into your Business Central environment via the Extension Management page or AL deployment.

### 2. Open SMS Setup

Search for **SMS Setup** in Business Central. The page will be created automatically on first open.

| Field | Description |
|---|---|
| Default Provider | `Golis` or `Telesom` — controls which codeunit handles sending |
| SMS Enabled on Sales | Master toggle — disables all automatic SMS when unchecked |
| Max Retry Attempts | How many times a failed message is retried before being abandoned |
| **Golis section** | |
| Golis SMS API Token | Bearer token from your Golis account |
| Default Sender ID | The sender name shown on the customer's phone |
| Golis API URL | Your Golis REST endpoint |
| **Telesom section** | |
| Telesom Username | API username |
| Telesom Password | API password |
| Telesom API URL | Telesom REST endpoint |
| Telesom Key | Signing key used in the MD5 hash |
| Telesom Sender ID | Sender name for Telesom messages |

### 3. Configure the Job Queue

To process the SMS queue automatically, create a Job Queue Entry pointing to:

- **Object Type to Run:** Codeunit
- **Object ID to Run:** `95052` (Send SMS)
- Set your preferred recurrence (e.g. every 5 minutes)

### 4. Set up per-customer opt-out (optional)

Open any **Customer Card**. The *Exclude from SMS* field is added to the contact section. Check it to suppress all SMS for that customer.

---

## Message Templates

Messages are built in `SMS Insert` (Codeunit 95041). Each document type has its own template:

| Document Type | Template variables |
|---|---|
| Invoice | Amount, Document No., Posting Date, Balance |
| Payment | Amount, Posting Date, Balance |
| Credit Memo | Amount, Document No., Posting Date, Balance |
| Refund | Amount, Posting Date, Balance |

To customise the message text, update the `Label` constants at the top of `SmsInsert-95041.Codeunit.al`.

---

## Balance Reminder Report

**Report 95181 – Send SMS Balance** sends a bulk balance reminder to all customers with an outstanding balance above $10 who have a valid phone number.

Run it from the **Reports** menu. A request page lets you specify the due date that appears in the message body. Messages are inserted into the SMS queue like any other transaction — they are not sent immediately.

---

## Phone Number Handling

The extension normalises phone numbers before sending:

1. Trims whitespace
2. Strips a leading `+` or `0`
3. Validates the prefix — accepts `61`, `63`, `90` (9-digit local) and `252` (12-digit international)
4. Prepends `252` to local numbers

Numbers that don't match are logged as failed and skipped. Multiple numbers in a single field can be separated with `&` — each receives its own message.

---

## Permissions

Assign the **SMS Permissions** permission set (`95040`) to any user who needs to read or write SMS Setup, SMS Message, and SMS Log records.

---

## Development

**Prerequisites**
- VS Code with the AL Language extension
- Business Central sandbox (BC 27+)
- Symbols downloaded via `al: Download Symbols`

**app.json ID range:** `95000 – 96000`

**Runtime:** `16.0` | **Application:** `27.0.0.0`

Clone the repo and open the `SMS/` folder in VS Code. Update `.vscode/launch.json` with your tenant ID and environment name, then hit `F5`.

---

## License

[MIT](https://opensource.org/licenses/MIT) © [omar-abdul](https://github.com/omar-abdul)
