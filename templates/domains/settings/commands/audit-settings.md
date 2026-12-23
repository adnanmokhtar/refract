---
description: "Use when asked to audit, review or check settings, preferences, configuration or admin options, or why a change does not take effect or differs between screens. Finds values from the wrong tenant, settings anyone can change, readable secrets, ignored options and risky defaults. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-settings [<path | key>]

Find settings that leak, can be changed by the wrong person, or do not do what the screen says. Read-only: it changes no setting, decrypts nothing, prints no secret.

## How to run

1. **Scope.** List every setting key, wherever it lives: tables, JSON columns, columns on user and organisation, environment, constants, admin screens. For each: who writes it, and **every place that reads it**. Print the count.
2. **Read every file whole**: store, resolver, cache, write endpoints, screens, defaults, migrations, and each reader. Read freely first: write down everything wrong, in your own words, before the questions.
3. **Put each question to every key**, not to the module.
4. **Follow five keys end to end**: one security, one secret, one number, one yes/no, one newest. Screen, request, check, row, cache, reader, effect.
5. **Refute.** Reopen the lines; try to clear the finding with a schema, guard or wrapper. Drop only with the quote that clears it.
6. **Print everything**, then ask once more: what would surprise an admin and fits no question?

## The questions

**!** blocker. *Safe* is what clears it.

**Whose value**
- **!** W1 Is tenant (and user) in every query and cache key? Is the target checked against the session?
- **!** W2 Can someone without the right change it: a general `PATCH`, a missing permission, a user-level row for an organisation key?
- W3 Can a user loosen what the organisation set?

**Which value**
- **!** V1 Do two places work out the same key differently, or with another default? Compare every reader, screen and jobs too.
- V2 Is text used as yes/no or number (`"false"`, `"0"`, `"10" + 1`)?
- V3 Are range, length and format checked on write? What does a bad stored row do on read: crash, or switch protection off?
- V4 Is "not set" lost when the default is saved as a choice?

**Secrets**
- **!** S1 Is one stored readable, sent to the browser, logged, cached, exported or kept in the history?
- S2 Do public settings carry internal keys along?

**Effect**
- E1 Is a key shown and saved but read by nothing? Is one read that no screen can set?
- E2 After a change: is the cache cleared after the commit, on every instance, for running jobs and open sessions?
- E3 Can two admins overwrite each other, or a form send back old values?
- E4 Does today's setting change past invoices, reports or contracts?

**Change**
- C1 Is each change recorded with who, old and new?
- C2 What did the newest keys do to existing customers? A default that turns something on or off for them, without a word, is a finding.
- C3 Does a missing environment value stop the start, or quietly use a development default?
- C4 Is a value read from the database many times per request?
- C5 Is a gradual release kept as a setting, or a customer's choice kept in the flag system?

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

NO-GO with any blocker. Every confirmed finding has its own line, low ones too, worst first, each complete by itself.
