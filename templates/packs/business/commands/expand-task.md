---
description: "Turns one line (\"make the list faster\") into a task somebody can build from: context, criteria, scope, next command. A larger idea: /analyze-task."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /expand-task "<brief>" [--to-board]

Not when the brief already has its criteria and scope, and not in the middle of the work.

**Work shipped in another repo** ("do the frontend for this"): run it in the repo that will do the work, and give it the other side's **Spec-ID** and real endpoints and payloads. If that spec already has this repo's half, skip this and run `/add-feature specs/<file>`.

## 1. Study, then ask once

1. Keep the brief word for word. Copy the sections, order and words of one or two recent specs in `specs/`; name them. None: use the shape below and print `Shape: business-pack default (no sibling specs)`; never halt for it.
2. [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), then [`study-before-build.md`](../../../snippets/study-before-build.md) § 1–5, and `ai/dynamic/changelog.md` in case someone started.
3. What the code, the rules or a precedent answers is not asked. The rest passes the second reader (§ 6; `questions-check.py` exits 0) and goes out in **one** round, with whichever is missing: what success looks like to the user; the page, error, number or ticket behind it; for whom; why now; what is off limits.
4. Still vague after one round, or no questions wanted on a vague brief: stop with the questions listed. No spec is written on an assumption, and a stakeholder's decision is flagged, never guessed.

## 2. Write it

Every line comes from the brief, an answer or the study. Each path exists. Criteria are `Given/When/Then` that can be tested. Say whether it is a bug, feature, refactor, spike or ops task: it decides the next command.

```markdown
## Task: <title>
### Brief                  <study-before-build.md § 6>
### Requirement list       <§ 6, when it has a spec or reaches more than one door or role: R<n> · <brief §> · <rule × door> · open>
### What exists today      <behaviour · precedent · every place · existing data · conflicts, with paths>
### Rules                  <user-story.md; only when what a user may do or the system decides changes; *(new)* on changed ones>
### Goal · Context         <one sentence · why now, from code or a business signal>
### Acceptance criteria    - Given <X>, when <Y>, then <Z>
### Scope (in) · Scope (out)      <out is never empty when the area is broad>
### Edge cases · Affected modules
### Estimated complexity   S / M / L: <why>
### Suggested flow         1. … 2. … 3. …
```

## 3. Save, file, hand over

- Return it in the chat; when a file is wanted, save `specs/<YYYYMMDD>-<slug>.md` with `Spec-ID: <slug>-<4char-hash>` on line one. Open decisions go to `ai/dynamic/decisions-pending.md`. The person confirms it is right.
- **`--to-board`**, only after that and with no question open: one card through `/task` § *Add mode* steps 3–7 (`## Acceptance Criteria`, labels, source; duplicates skipped; `addTo`, never a pick list; one confirmation). The brief never goes on the card. After `study-before-build.md` § 0's `git check-ignore` line, write one file, `ops-local/refine/<card-key>/brief.md`, in the shape of `/task` § 1 (*One file per card*): criteria in `Done when`, the study in `Where it reaches`, decisions and the OK (the role and the date) as answered `Questions`; then `task-briefs.py push <card-key>` (exit codes: [`task-full.md`](../../../snippets/task-full.md) § *Board comments*).
- Heavily edited by the person: `/learn-from-task`.

End with **one** next command: `Next: /add-feature specs/<YYYYMMDD>-<slug>.md`, or `/fix-bug`, `/analyze-task`, `/enhance-ui`.
