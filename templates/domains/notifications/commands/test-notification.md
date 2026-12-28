---
description: "Tests email, SMS, push or WhatsApp by sending one real message per channel to a test recipient and reporting what the provider says happened. For a changed template, provider, credential or domain, or messages that do not arrive."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /test-notification [--template=<name>] [--channel=<email|sms|push|whatsapp>] [--provider=<name>] [--to=<test recipient>] [--debug]

Proves that each channel really delivers, to a test recipient only.

## Before sending: stop if any of these fails

- Recipients come from the test settings (`TEST_EMAIL`, `TEST_PHONE`, `TEST_FCM_TOKEN`, `TEST_WHATSAPP_NUMBER`). `--to` must be one of them, or an address the user just typed as their own.
- The environment is local or staging. Production only when the user says so.
- The data is made up: no real customer's name or order.
- A message that costs money is announced first.

## Read, then send

Put `.claude/lenses/notifications-review.md` to the send service, worker, adapters, template, preference and suppression tables, and webhook handlers. A fault you can already see is reported even when the message arrives.

Send through the project's own service and worker: a direct call proves only the provider. A preference check is part of the test; add a test recipient that opted in instead of a bypass.

| Channel | How to see the end result | Traps |
|---|---|---|
| Email, SES | delivery, bounce or complaint event for the `MessageId` | the sandbox sends only to verified addresses. `success@`, `bounce@` and `complaint@simulator.amazonses.com` exercise each path |
| Email, other | the provider's event API or webhook for its message id | "accepted" is not delivered |
| SMS, Twilio | status callback, or fetch the `sid` until final | test credentials and magic numbers never deliver and send no callback. Error 21610: this number sent STOP |
| Push, FCM | a dry run proves payload and token; only the device proves arrival | `UNREGISTERED`: delete the token |
| WhatsApp | `statuses[]` webhook for the `wamid` | outside the 24-hour customer window only an approved template goes (131047). The API version comes from the project's settings; check that it is still supported |

An email that arrived: `Authentication-Results` shows SPF, DKIM **and** DMARC pass for the visible From domain; marketing has `List-Unsubscribe` and `List-Unsubscribe-Post`. Open the unsubscribe link and check that the preference changed.

Then try to break it: the same event twice; an opted-out person (`skipped`, with the reason saved); a bounce address (suppressed, the next send skipped); a long or non-Latin text by SMS (one character outside GSM-7 shortens every segment: how many are billed?); a missing translation or field (a clear failure, never `undefined`); every language the template claims, right-to-left too.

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

`delivered` needs the provider's own final event; without it `UNKNOWN`, with the time waited. FCM dry run: `VALID, delivery not proved`. INCOMPLETE when a wired channel was not tested. Never print a credential, or a full token or phone number.
