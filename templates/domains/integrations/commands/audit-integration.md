---
description: "Audits an integration with an outside service (CRM, accounting, calendar, shipping, chat), or why a sync stopped, duplicated or lost records: leaked or cross-tenant tokens, unsafe retries, duplicate writes, silent drift. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-integration [<vendor or path>]

Finds what will break, leak or drift in a vendor integration. Changes no code, calls no vendor, prints no secret. Large scope: split by vendor, never by question.

Read the client, connection model and migrations, OAuth callback, jobs, webhook handlers, routes that call it, logger and queue settings, and follow one record from the vendor to your table and back. Then put each question to every place it applies: most of these faults are something missing, and one right call clears no other. What refutes: a wrapper, a base class, an SDK default at the locked version, a unique key. In doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Credentials**
- C1 ! Token, key or signing secret stored readable, committed, or sent to the browser?
- C2 ! Can a request choose the connection? Where does a job's tenant come from?
- C3 Renewed before expiry by one caller at a time, the rotated refresh token saved? An in-memory promise covers one process only.
- C4 On `invalid_grant`, is `needs_reauth` really committed, or rolled back by the throw?
- C5 OAuth callback: is `state` checked against the session that started it? Scopes wider than used?
- C6 Does disconnecting revoke and delete the token, and stop its jobs?

**Calls out**
- O1 ! Which calls bypass the client? List every one: URL, SDK, timeout, retry.
- O2 ! A create retried with no idempotency key? Do SDK, client and queue each retry, multiplying attempts?
- O3 Is `Retry-After` obeyed, both as seconds and as a date? Jitter?
- O4 Does the breaker let a probe through after an outage? Does a 4xx trip it? Is it shared with an unrelated vendor or tenant?
- O5 A call inside a database transaction, or on a request that did not need its answer?
- O6 Is every page read? Does the loop end on an empty or repeated cursor?
- O7 Does an error answer inside a 200 pass as success?

**Writes in**
- W1 ! Can a second delivery make a second row? Look for the unique key and an upsert that names it.
- W2 Can an older update overwrite a newer one?
- W3 ! An event marked done before its effect commits, or its failure swallowed?
- W4 Two-way: does our own change come back as an event and loop? Who wins when both sides changed?
- W5 Money, dates, time zones, vendor enums: exact? What does an unknown enum value do?

**Inbound**
- N1 ! A webhook acted on before its signature is checked, or checked on a re-serialised body?
- N2 ! A payload in a table with no schema? Can it set tenant, role or price?
- N3 Is an event's tenant looked up from the vendor account id, or believed from the body?
- N4 Do vendor-supplied URLs get fetched?

**Drift and running it**
- D1 A scheduled comparison? Does it see deletions? Can a failed or partial listing delete rows?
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

A line per finding, low ones too, worst first, never "and similar"; what is missing is anchored at the line that needs it. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read. Something only a live credential can show is `Unconfirmed: needs a runtime check`.
