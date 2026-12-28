---
description: "Audits settings, preferences, configuration or admin options, or why a change does not take effect or differs between screens: values from the wrong tenant, settings anyone can change, readable secrets, ignored options, risky defaults. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-settings [<path | key>]

Finds settings that leak, can be changed by the wrong person, or do not do what the screen says. Read-only: changes no setting, decrypts nothing, prints no secret.

List every setting key, wherever it lives (tables, JSON columns, columns on user and organisation, environment, constants, admin screens), who writes it, and **every place that reads it**. Follow five keys end to end, one security, one secret, one number, one yes/no, one newest: screen, request, check, row, cache, reader, effect.

Then put each question to every key, not to the module. A finding falls only to a quoted schema, guard or wrapper this reader or writer uses; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Whose value**
- W1 ! Tenant (and user) in every query and cache key? The target checked against the session?
- W2 ! Can someone without the right change it: a general `PATCH`, a missing permission, a user-level row for an organisation key?
- W3 Can a user loosen what the organisation set?

**Which value**
- V1 ! Do two places work out the same key differently, or with another default? Screens and jobs too.
- V2 Text used as yes/no or number (`"false"`, `"0"`, `"10" + 1`)?
- V3 Range and format checked on write? What does a bad stored row do on read: crash, or switch protection off?
- V4 Is "not set" lost when the default is saved as a choice?

**Secrets**
- S1 ! One stored readable, sent to the browser, logged, cached, exported or kept in the history?
- S2 Do public settings carry internal keys along?

**Effect**
- E1 A key shown and saved but read by nothing? One read that no screen can set?
- E2 After a change: is the cache cleared after the commit, on every instance, for running jobs and open sessions?
- E3 Can two admins overwrite each other, or a form send back old values?
- E4 Does today's setting change past invoices, reports or contracts?

**Change**
- C1 Each change recorded with who, old and new?
- C2 What did the newest keys do to existing customers? A default that turns something on or off for them, without a word, is a finding.
- C3 Does a missing environment value stop the start, or quietly use a development default?
- C4 A value read from the database many times per request?
- C5 A gradual release kept as a setting, or a customer's choice kept in the flag system?

## Report

```
## Settings audit: <NO-GO | GO-UNVERIFIED (n) | GO>   keys=<n>   readers checked=<n>/<n>
Order in force: <system → organisation → user, path:line | differs: …>
<key>  type  default  who may set  who may see  readers  recorded    ← one row per key, or the odd ones when many
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <who gets what they should not, or what the admin sees not happen>. Fix: <…>
Unconfirmed: <path:line> · <what would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. A line per finding, low ones too, worst first.
