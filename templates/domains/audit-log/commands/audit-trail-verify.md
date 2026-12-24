---
description: "Use when asked to audit, review, check or verify an audit log, audit trail or activity history: is every sensitive action recorded, can rows be changed, is the hash chain whole. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-trail-verify [--from <seq> --to <seq>] [--coverage-only | --integrity-only] [--replica]

Two questions: is everything recorded that should be, and are the rows still what was written? Data is only read. Production only through a replica or a copy.

## Coverage

1. **Find the log**: table and its migrations, grants, triggers, the writer, the cleaner, every caller, the reader, every job that touches the table. An application log is not an audit log. None found: that is the finding, and the list of actions below still gets made.
2. **Read those files whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **List every sensitive action in the code**, not only those with a call: sign-in and failure, password and MFA, roles, exports and bulk reads, overrides, acting as a user, every delete, erase and purge, settings that open access. Look in jobs, scripts and admin panels too.
4. **For each, follow the path to its audit write**: same transaction or outbox, own transaction for a refusal, not awaited, swallowed, or none.
5. **Then put every question of `.claude/lenses/audit-log-review.md`** to the log and to each action.

## Integrity (needs a database you were told you may read)

1. Read the scheme from the code: hash columns, canonical form per `hash_version`, head table, anchors. No chain and no anchor: report it, do not call it a pass.
2. Over the range (default the last 30 days), per chain: compute each hash with the project's own function, compare it with the stored one, compare `prev_hash` with the row before, check that chain numbers have no hole, compare the heads with the anchors kept outside.
3. The first difference: is it one row, or every row of one `hash_version`? The second is a wrong format in the check, not tampering. Holes in a plain database sequence prove nothing.
4. Ask the database who may change the table: owner, grants, triggers that are enabled. Migrations say what was meant.

No database: write `Integrity: NOT RUN`, never a pass.

## Refute and report

Drop a note only when you can quote what makes it right: a trigger that writes the row, a base class, a locked bucket. In doubt: `Unconfirmed`.

```
## /audit-trail-verify: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> actions · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <action or part>  <what could happen with no trace, or be changed unseen>. Fix: <in the project's writer>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Action | Where it happens | Audit write | How |
| <name> | <path:line> | <path:line or NONE> | same transaction / outbox / own transaction / not awaited / swallowed |
Integrity: chain <id> · seq <lo..hi> · <n> rows · <n> differ (first: seq, computed, stored) · <n> holes · anchors <n>/<n> | NOT RUN (<why>)
## What to do next
```

- Every action has a row, every confirmed finding its own line, worst first.
- **NO-GO**: a BLOCKER or HIGH, a hash that differs, or a hole. **GO-UNVERIFIED (n)**: none, but n open items, integrity not run included. **GO**: neither.
- A difference in the chain may be evidence: change nothing, note the time and range, tell the person first.
