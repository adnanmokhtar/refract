---
description: "Code vs documented conventions: dispatches align's oracle when installed; logs divergences to drift-log.md."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /detect-drift [path]

Finds where the code and the written conventions no longer agree, and says which side to change. Conventions only: everything else wrong with the knowledge is `/audit-knowledge`. It changes no code.

Not in the middle of a feature, on a dirty tree, or right after `/setup-project`. No `ai/conventions.md` or `.claude/rules/`: stop and send to `/refresh-knowledge`.

## 1. Read

`ai/conventions.md`, `.claude/rules/*.md`, `.claude/codebase-profile.md`, `ai/business-domain.md`, `.claude/drift-ignore.txt`. Then the **contested set**, from both places: `ai/conventions.md` § Unsettled conventions, and `grep '\[CONTESTED:' .claude/_extracted-codebase.md`. Neither readable: print `contested set: unavailable`, never "none".

## 2. Compare

- **align installed** (`.claude/skills/convention-oracle/SKILL.md`): run `convention-oracle` and map its result. A site breaking a rule a linter or a person set (T1, T2): `code-vs-rule`. Most sites and the newest files follow the other shape (AL-04): `rule-vs-reality`. A written rule no tool enforces (AL-03): `rule-vs-reality`, fix "enforce it". A split (AL-02), a contested category, or a generated rule nobody ratified (T2g): `ambiguous`.
- **Without align**: `@convention-drift-detector`.

Each finding: `file:line`, the rule's `file:line`, severity, and one outcome.

| Category | Outcome |
|---|---|
| `code-vs-rule` | FIX CODE |
| `rule-vs-reality` | UPDATE CONVENTION |
| `rule-vs-rule` | decide, by an ADR |
| `intentional-exception` | WRITE ADR |
| `ambiguous` | a person decides |
| `false-positive` (generated, vendored, fixture) | REJECT, add the path to `.claude/drift-ignore.txt` |

**A contested category is one `ambiguous` row** with both counts and one citation a side. Files on the smaller side follow a convention this code really has: never FIX CODE for them. A finding whose rule does not really say that is dropped.

High: security, tenant isolation, money, data. Medium: a divergence several people meet. Low: cosmetic.

## 3. Record

- `ai/dynamic/drift-log.md`: each finding, in the shape that file's `## Format per entry` declares, open.
- Contested categories: `ai/dynamic/decisions-pending.md`, not the drift log.
- Two rules that contradict: `decisions-pending.md` and `ai/status.md` § Blockers as `BLOCKED`.
- A high one: a line in `ai/status.md` § Recent Changes. Always a line in `ai/dynamic/changelog.md`.
- Never edit a convention here.

Check that the log was really written. The same class came back from an earlier run: propose a lint rule in `ai/dynamic/feedback-learned.md`. More than 30% `rule-vs-reality`: the conventions are old, run `/refresh-knowledge`.

## 4. Report

```
## /detect-drift: <commit> · <date>
<file:line>  high  <what the code does>, against <rule file:line> "<the rule>". FIX CODE
<rule file:line>  low  <what it says>; the code: <n> of <m> do <other>. UPDATE CONVENTION
```

End with `## What to do next`, one numbered list: DO NOW (high FIX CODE, stale conventions), REVIEW (medium, `ambiguous`, `rule-vs-rule`), OPTIONAL (low), each with `file:line`, fix, and for DO NOW the check; name the command where one does it (`/align`, `/refresh-knowledge`, `/promote-pattern`). No drift: one line.
