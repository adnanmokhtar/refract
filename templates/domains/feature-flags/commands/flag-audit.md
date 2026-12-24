---
description: "Use when asked to audit, review or check feature flags: old flags nobody removed, flags with no owner, a flag used as permission, what happens when the flag service is down. Read-only; ends with a verdict and a removal list."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /flag-audit [flag or path | whole repo] [--provider=<name>]

Which flags are dangerous, and which are finished? Changes no flag and no code. `--provider` also reads the live state (percent, last change, last asked) with a read-only key already in the environment. Never ask for a key in the chat. Without it, those columns stay empty.

## How to run

1. **Two lists.** The declared: `flags.*`, the vendor's export, a `feature_flags` table, environment names. The used: `rg -n "isOn|isEnabled|is_enabled|variation|getFeature|useFlag|useFeature|getBooleanValue|FEATURE_|feature_flag"`, plus the project's own wrapper, in web, server, jobs, mobile and templates. Keys built from parts are listed as not followed.
2. **Read every file that asks for a flag, whole and freely, first**, and the wrapper. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/feature-flags-review.md` to each flag in turn.
4. **Play three moments** for each flag: the service does not answer at start-up; it is switched off after a week on; two people of one tenant have different answers.
5. **Refute**: a permission check on the route as well, a default inside the wrapper, a client that answers from memory in a loop, an off switch that is meant to stay. Drop a note only when you can quote it. In doubt it stays, as `Unconfirmed`. With the code-quality pack, take flags with one value everywhere from `dead-code-scan`.
6. Print everything that stands, then ask once more: what else is wrong that no question named?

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

States: `active`, `REMOVE` (at 0 or 100 percent for over 14 days), `PAST END`, `NO OWNER`, `NOT DECLARED`, `NEVER ASKED`.

- "Remove" needs the live state or the owner's word: code does not show the percent. "Never asked" needs old mobile versions checked.
- An open flag that decides access, or whose default is the unsafe side, is **NO-GO**. Old flags alone are not.
- Asked for a record: save it as `ai/audits/flag-audit-<date>.md`.
