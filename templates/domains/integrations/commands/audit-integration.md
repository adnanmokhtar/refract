---
description: "Use when asked to audit, review or check an integration with an outside service (CRM, accounting, calendar, shipping, chat), or why a sync stopped, duplicated or lost records. Finds leaked or cross-tenant tokens, unsafe retries, missing timeouts, duplicate writes and silent drift. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-integration [<vendor or path>]

Finds what will break, leak or drift in a vendor integration. Changes no code, calls no vendor, prints no secret.

## How to run

1. **Scope.** The named vendor, else every one: client, connection model and migrations, OAuth callback, jobs, webhook handlers, routes that call it, logger and queue settings. Count the files.
2. **Read every file whole, freely, first.** Note everything wrong, of any kind, with `path:line`. Follow one record from the vendor to your table and back.
3. **Then put each question below to every place it applies**, for what you did not see. Most of these faults are something missing. One right call clears no other.
4. **Refute.** Drop a note only when you can quote what makes it right: wrapper, base class, SDK default at the locked version, unique key, infrastructure. In doubt it stays, as `Unconfirmed`.
5. **Print everything that stands**, then ask: what else is wrong that no question named?

Large scope: split by vendor, never by question.

## The questions

**!** blocker. *Safe* is what clears it.

**Credentials**
- C1 ! Is a token, key or signing secret stored readable, committed, or sent to the browser? *Safe:* encrypted type or secrets manager, read back only at the call.
- C2 ! Can a request choose the connection? *Safe:* the query also filters on the session's tenant. Jobs too: where does the job's tenant come from?
- C3 Is the token renewed before expiry, by one caller at a time, with the rotated refresh token saved? *Safe:* a lock or lease shared by all processes; an in-memory promise covers one.
- C4 What happens on `invalid_grant`? Is `needs_reauth` really committed, or rolled back by the throw?
- C5 OAuth callback: is `state` checked against the session that started it? Are scopes wider than used?
- C6 Does disconnecting revoke and delete the token, and stop its jobs?

**Calls out**
- O1 ! Which calls bypass the client? List every one: URL, SDK, timeout, retry. *Safe:* an SDK whose own timeout and retries you can quote.
- O2 ! Is a create retried with no idempotency key? Do SDK, client and queue each retry, multiplying attempts?
- O3 Is `Retry-After` obeyed, both as seconds and as a date? Is there jitter?
- O4 Does the breaker reopen after an outage? Does a 4xx trip it? Is it shared with an unrelated vendor or tenant?
- O5 Is a call made inside a database transaction, or on a request that did not need its answer?
- O6 Is every page read? Does the loop end on an empty or repeated cursor?
- O7 Does an error answer inside a 200 pass as success?

**Writes in**
- W1 ! Can a second delivery make a second row? *Safe:* a unique key in the schema on the vendor's id with tenant and provider, and an upsert that names it.
- W2 Can an older update overwrite a newer one?
- W3 ! Is an event marked done before its effect commits, or its failure swallowed?
- W4 In a two-way sync, does our own change come back as an event and loop? Who wins when both sides changed?
- W5 Do money, dates, time zones and vendor enums convert exactly? What does an unknown enum value do?

**Inbound**
- N1 ! Is a webhook acted on before its signature is checked, on a re-serialised body, or not at all?
- N2 ! Does a payload or API answer reach a table with no schema? Can it set tenant, role or price?
- N3 Is the tenant of an event looked up from the vendor account id, or believed from the body?
- N4 Do vendor-supplied URLs get fetched?

**Drift and running it**
- D1 Is there a scheduled comparison? Does it see deletions? Can a failed or partial listing delete rows?
- D2 Is the cursor moved before the work succeeded, or past records changed while it ran?
- D3 ! Does a token, header or payload with personal data reach a log, error or trace?
- D4 Who learns that a sync stopped? Where do failed events go?

## Report

```
## /audit-integration: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<vendors>   <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <C1 … D4 | other>  <what goes wrong, for whom, when>. Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <class>  <what is open> · <check that settles it>
Classes: C1 <found n | looked, none | N/A why> … D4 · other <n>
## What to do next
```

Every confirmed finding has its own line, low ones too, worst first, each complete by itself; never "and similar". What is missing is anchored at the line that needs it. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read. Something only a live credential can show is `Unconfirmed: needs a runtime check`.
