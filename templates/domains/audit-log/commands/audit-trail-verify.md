---
description: "Verifies an audit log or activity history: is every sensitive action recorded, can rows be changed, is the hash chain whole. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-trail-verify [--from <seq> --to <seq>] [--coverage-only | --integrity-only] [--replica]

Is everything recorded that should be, and are the rows still what was written? Data is only read. Production only through a replica or a copy.

## Coverage

Find the log: table, migrations, grants, triggers, writer, cleaner, reader, every job that touches it. An application log is not one; none found is the finding, and the list below still gets made.

List every sensitive action **in the code**, not only those with a call: sign-in and failure, password and MFA, roles, exports and bulk reads, overrides, acting as a user, every delete, erase and purge, settings that open access; in jobs, scripts and admin panels too. Follow each to its audit write. Then put `.claude/lenses/audit-log-review.md` to the log and to each action. What refutes: a trigger that writes the row, a base class, a locked bucket. In doubt: `Unconfirmed`.

## Integrity (needs a database you were told you may read)

1. Read the scheme from the code: hash columns, canonical form per `hash_version`, head table, anchors. No chain and no anchor is a finding, not a pass.
2. Over the range (default the last 30 days), per chain: recompute each hash with the project's own function, compare `prev_hash` with the row before, look for holes in chain numbers, compare the heads with the anchors kept outside.
3. The first difference: one row, or every row of one `hash_version`? The second is a wrong format in the check, not tampering. Holes in a plain database sequence prove nothing.
4. Ask the database who may change the table (owner, grants, enabled triggers): migrations say only what was meant.

No database: `Integrity: NOT RUN`, never a pass.

## Report

```
## /audit-trail-verify: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> actions · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <action or part>  <what could happen with no trace, or be changed unseen>. Fix: <in the project's writer>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Action | Where it happens | Audit write | How |
| <name> | <path:line> | <path:line or NONE> | same transaction / outbox / own transaction / not awaited / swallowed |
Integrity: chain <id> · seq <lo..hi> · <n> rows · <n> differ (first: seq, computed, stored) · <n> holes · anchors <n>/<n> | NOT RUN (<why>)
## What to do next
```

Every action has a row, every finding a line, worst first; **!** in the lens is a BLOCKER. **NO-GO**: a BLOCKER or HIGH, a hash that differs, or a hole. **GO-UNVERIFIED (n)**: only open items, integrity not run included. **GO**: neither. A difference in the chain may be evidence: change nothing, note the time and range, tell the person first.
