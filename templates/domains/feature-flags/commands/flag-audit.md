---
description: "Audits feature flags: old flags nobody removed, flags with no owner, a flag used as permission, what happens when the flag service is down. Read-only; ends with a verdict and a removal list."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /flag-audit [flag or path | whole repo] [--provider=<name>]

Which flags are dangerous, and which are finished? Changes no flag and no code. `--provider` also reads the live state (percent, last change, last asked) with a read-only key already in the environment. Never ask for a key in the chat. Without it, those columns stay empty.

Make two lists. The declared: `flags.*`, the vendor's export, a `feature_flags` table, environment names. The used: vendor calls and the project's own wrapper, in web, server, jobs, mobile and templates; keys built from parts are listed as not followed.

Put `.claude/lenses/feature-flags-review.md` to each flag, and play three moments: the service does not answer at start-up; it is switched off after a week on; two people of one tenant have different answers.

What refutes: a permission check on the route as well, a default inside the wrapper, a client that answers from memory in a loop, an off switch that is meant to stay. In doubt it stays, as `Unconfirmed`. With the code-quality pack, take flags with one value everywhere from `dead-code-scan`.

## Report

```
## /flag-audit: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> declared, <n> used, live state <read | not read>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <flag>  <what happens to whom, when>
  Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Flag | Kind | Owner | Ends | Percent, since | Asked at | State |
## Remove now
<flag>: keep <branch>, delete <path:line, ...>, then the entry
## What to do next
```

States: `active`, `REMOVE` (at 0 or 100 percent for over 14 days), `PAST END`, `NO OWNER`, `NOT DECLARED`, `NEVER ASKED`. "Remove" needs the live state or the owner's word: code does not show the percent. "Never asked" needs old mobile versions checked.

An open flag that decides access, or whose default is the unsafe side, is **NO-GO**; old flags alone are not. **GO-UNVERIFIED (n)**: only open items. Asked for a record: `ai/audits/flag-audit-<date>.md`.
