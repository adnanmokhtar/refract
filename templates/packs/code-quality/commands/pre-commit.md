---
description: "Says whether the STAGED files may be committed: the project's own lint, type check and tests (stops on red), secrets, missing tests, one review, a change brief. Refuses on any blocker and edits nothing. Not for a branch (/review-changes) or a repo pulse (/check-health)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /pre-commit

May this commit be made? Scope: `git diff --cached`. Nothing staged: say so and stop. It fixes nothing and writes only the one-line notes named at the end.

## 1. The project's own checks, first

Run the lint, type check and test commands the project declares, on the staged files where the tool allows it: `vitest related`, `jest --findRelatedTests`, else the suites that cover them. Bring in no other tool, flag or style. A missing check: say it is missing. A check that needs the whole repo is a note, not a wider run.

**Any red: stop here.** `REQUEST_CHANGES (mechanical-red)`, no agent.

## 2. On every commit, whatever its files

- **Secrets**, in every staged file, tests and seeds included: `secret-scan-method`. Not installed: search the added lines for key prefixes, private keys, `postgres://…:…@` and long random strings, and refuse a staged `.env`, `*.pem`, `*.p12`, `id_rsa` or service-account JSON whatever it holds. A real one is a **blocker**: after the commit it costs a history rewrite and a new key. Print its place, never its value.
- **New behaviour with no test**, even when no test file is staged: `coverage-gap`, else search the tests for each added function, branch and write. A request; a **blocker** on a security, saved-data or write path.
- **Change brief:** when [`change-brief`](../skills/change-brief/SKILL.md) says the change needs one, check it; the commit body has none: write it first. Missing or failing is a **blocker**.
- **A newly added package:** `security-auditor` with `deps-audit`. Unexplained on a security or data path: a blocker.

## 3. One review

- `code-reviewer` on the staged diff, and the readers a file kind needs: [`review-changes-full.md`](../../../snippets/review-changes-full.md) § *The panel*.
- The code-quality detectors by signal: [`review-changes.md`](review-changes.md) § Code-quality detectors (this pack), by signal on the changed lines. Staged lines only.

Their rows are candidates until you have tried to break them ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). A fault on a line not staged is Pre-existing and never blocks. Not installed, or did not return: `UNREVIEWED(<axis>)`, and the gate is incomplete. A stand-in check is written `inline:<skill>`.

With half a file staged (`git add -p`), the tests and agents see the unstaged half too: say so.

## 4. The verdict

- `REQUEST_CHANGES`: any blocker. The commit is refused; a blocker is never moved to "the next commit".
- `APPROVED_WITH_REQUESTS`: requests only. `APPROVED`: nits or nothing.

Before a push, run the project's push level ([`test-level.md`](../../../snippets/test-level.md)); the whole suite needs the person's word. This runs beside git hooks, not instead of them.

```
Pre-commit: REQUEST_CHANGES · 4 staged files
Checks: lint PASS · types PASS · tests PASS (12/12, vitest related)
Secrets: none · Missing tests: 1 · Brief: PASS · Readers: code-reviewer, api-reviewer · Detectors: error-handling-scan (0)
Blockers (1)
  src/orders/orders.service.ts:42  raw query with no tenant filter: one tenant reads another's orders. Fix: use the tenant-scoped repository.
Requests (1)
  src/orders/orders.controller.ts:88  no test for the new 404
```

The same blocker in 3 commits: one line in `ai/dynamic/learned-patterns.md`. A verdict the user overruled: one line in `ai/dynamic/feedback-learned.md`.
