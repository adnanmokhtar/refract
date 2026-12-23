---
description: "Author an operational runbook (incident, deploy, rollback, on-call) beside the project's runbooks: verify-after each step, rollback, drill status."
kind: command
pack: documentation
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-runbook <name> [<description>] [--type=<incident|deploy|rollback|migration|cutover|on-call>] [--related-adr=<NNN>] [--related-feature=<id>]

A runbook lets the next person on call fix it at two in the morning without calling its author. Not for a one-off task, an architecture choice (`/add-adr`), or how a feature works (`/doc-refresh`): say so and stop.

## 1. Find where runbooks live

```bash
export GIT_OPTIONAL_LOCKS=0
rg --files -g '**/{runbooks,runbook,playbooks,ops}/**/*.{md,mdx}' -g '**/RUNBOOK*.md' -g '!**/node_modules/**' -g '!**/{test,tests,fixtures}/**' . | sed 's|/[^/]*$||' | sort | uniq -c | sort -rn | head -5
rg -l --pcre2 '(?im)^#{1,3}\s*(rollback|mitigation|escalation)\b' -g '*.md' -g '!**/node_modules/**' -g '!ai/audits/**' . | head -10    # runbooks named otherwise, found by content
```

The folder with the most runbooks wins; two that compete: ask. None: ask where it goes (offer `docs/runbooks/`), and say it is the first. ADRs live where `/add-adr` finds them.

A runbook with this name exists: under `askPolicy` `technical: ask`, ask; under `technical: decide`, update it when it covers the same case, else add a qualifier to the name, and say which.

## 2. Gather

In one round: what makes someone open it, what they need first (role, tool, window, a second person), who owns it, how often it is used. Read one or two sibling runbooks and copy their sections, order and header fields; read the manifests, scripts and alert rules the steps will name.

## 3. Write

```markdown
# Runbook: <name>

> **Trigger**: <the event or alert, by its real name>
> **Owner**: <team or rotation>
> **Last drill**: <date it was really run | not-yet-run>
> **Severity**: <P0 to P3> · **Time**: <min to max>

## When to use it, and when not
- <signal that means this runbook> · <signal that means another, linked>

## Prerequisites
- [ ] <the exact role, tool, credential, window, second person>

## Steps
### Step 1: <action>
    <the exact command>
**Verify after**: <what you see when it worked>. If not: <go to step n, or roll back>

## Rollback
1. <action>
**Verify**: <what proves the old state is back>

## Common failures
| What you see | Cause | Do |

## Afterwards
- [ ] Incident log, people told, postmortem at P1 and above, this runbook corrected

## Related
- ADRs, other runbooks, dashboard, pager rotation
```

Rules with no exception:
- **Every step has a "Verify after".**
- **A rollback always exists.** When going back is impossible, write how to fix forward.
- **Prerequisites are exact:** the role's name, not "access".
- **`Last drill` is the truth:** a date only when the steps were run, else `not-yet-run`.

## 4. Check

A step whose command does not exist fails when nobody can think. For each one:

- **Scripts, targets and flags** exist in the manifest, the Makefile or the script's own parser; **paths** exist; **resources** (workload, namespace, service, queue, alert) have exactly the name the manifests declare. One that does not is `BROKEN`: name the line and fix it, or remove the step.
- With the engine installed: `python3 -I .claude/skills/doc-drift-scan/scripts/doc-claims.py . --docs=<file> --lanes=paths,scripts,flags,resources`. Exit 0 clean, 1 lists DK-1 and DK-2 rows, 2 is blocked, never clean.
- A command against live systems that the repo cannot confirm is `UNVERIFIED (live-infra)`. Never run it to find out.
- Every linked ADR, runbook and `--related-feature` id exists. Add the link to the ADR's index row when one is named.

## Report

```
## /add-runbook: <path>
Steps <n>, each verified after: yes · rollback: yes · commands BROKEN <n>, UNVERIFIED <n> · links <n>/<n> · Last drill: <…>
Status: PRODUCTION-GRADE | AUTHORED-UNPROVEN: <what is not proven>
```

- `PRODUCTION-GRADE`: a real drill date, no `BROKEN` command, every link good.
- `AUTHORED-UNPROVEN`: anything else, and the normal result for a new runbook. It ships, marked for a drill before its first real use.

Offer a quarterly drill for an incident runbook. One used more than three times a quarter should be automated: say so.
