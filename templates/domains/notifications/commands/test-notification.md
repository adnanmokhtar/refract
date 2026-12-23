---
description: "Use when asked to test, check or debug email, SMS, push or WhatsApp sending: after changing a template, provider, credential or sending domain, or when messages do not arrive. Reads the send path, sends one real test message per channel to a test recipient and reports what the provider says happened."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /test-notification [--template=<name>] [--channel=<email|sms|push|whatsapp>] [--provider=<name>] [--to=<test recipient>] [--debug]

Proves that each channel really delivers, to a test recipient only.

## Before sending: stop if any of these fails

- Recipients come from the test settings (`TEST_EMAIL`, `TEST_PHONE`, `TEST_FCM_TOKEN`, `TEST_WHATSAPP_NUMBER`). `--to` must be one of them, or an address the user just typed as their own.
- The environment is local or staging. Production only when the user says so.
- The data is made up: no real customer's name or order.
- A message that costs money is announced first.

## 1. Read the send path first

Read whole: the send service, worker, adapters, chosen template, preference and suppression tables, and provider webhook handlers. Put `.claude/lenses/notifications-review.md` to them. A fault you can already see is reported even when the test message arrives.

## 2. Send

Go through the project's own service and worker, not a direct provider call: a direct call proves only the provider. A preference check is part of the test; add a test recipient that opted in instead of a bypass.

| Channel | How to see the end result | Traps |
|---|---|---|
| Email, SES | delivery, bounce or complaint event (SNS, SQS, EventBridge) for the `MessageId` | the sandbox sends only to verified addresses. `success@`, `bounce@` and `complaint@simulator.amazonses.com` exercise each path |
| Email, other | the provider's event API or webhook for its message id | "accepted" is not delivered |
| SMS, Twilio | status callback, or fetch the `sid` until final | test credentials and magic numbers never deliver and send no callback: they prove the request only. Error 21610: this number sent STOP |
| Push, FCM | a dry run proves payload and token; only the device proves arrival | `UNREGISTERED`: delete the token |
| WhatsApp | `statuses[]` webhook for the `wamid` | outside the 24-hour customer window only an approved template goes (131047). Take the API version from the project's settings, and check that it is still supported |

For anything else, read the provider's current page on test mode and message status.

For an email that arrived, read its headers: `Authentication-Results` shows SPF, DKIM **and** DMARC pass for the visible From domain; `List-Unsubscribe` and `List-Unsubscribe-Post` on marketing. Open the unsubscribe link and check that the preference changed.

## 3. Try to break it

- The same event twice: one message.
- An opted-out test person: `skipped`, with the reason saved.
- A bounce address: suppressed, and the next send skipped.
- A long or non-Latin text by SMS: how many segments are billed? One character outside GSM-7 shortens every segment.
- A missing translation or data field: a clear failure, never `undefined` in the message.
- `--template`: every language it claims, right-to-left too.

## Report

```
## /test-notification: <PASS | FAIL | INCOMPLETE>   env=<…>   template=<…>
<channel> (<provider>)  id=<provider's id>  accepted <ms>  final=<delivered | bounced | failed | UNKNOWN after s>
  auth: spf/dkim/dmarc <…> · unsubscribe <…> · segments <n> · private data in text: <none | field>
  <finding with path:line, or the error code and what it means>
Found while reading: <path:line>  <what goes wrong, for whom>. Fix: <…>
Not tested: <channel> · <what is missing>
## What to do next
```

- `delivered` needs the provider's own final event. Without it: `UNKNOWN`, with the time waited. FCM dry run: `VALID, delivery not proved`.
- INCOMPLETE when a wired channel was not tested.
- Never print a credential, or a full token or phone number.
