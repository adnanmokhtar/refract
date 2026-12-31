---
description: "Weekly or milestone pulse of the whole repo, with no diff: the project's checks must be green, then each area gets RED, AMBER or GREEN and one ordered plan. Not for a branch (/review-changes), staged files (/pre-commit), a deep ranked audit (/audit) or the .claude setup (/setup-project-health)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /check-health

How is the repo, today? On the default branch, weekly or before a milestone, never in the middle of a feature. It writes its report and fixes nothing.

## 1. The checks, first

Install from the lockfile, lint, type check, build, and test **with coverage**, using the project's own commands (typing `/check-health` is the person's word for the whole test run; with `.claude/testing.json`, use its `full`). **Any red: stop, report it, run no agent.**

- **Coverage** is printed only from this run's tool output. No tool: `coverage n/a (no coverage tool configured)`, and that is a finding. Never a remembered number.
- **Anchors:** where `.claude/codebase-profile.md` exists, `~/.claude/scripts/apply-anchors.sh . --check`. Exit 1: `FAIL Anchors <n> stale`, and the command it prints goes into the plan. No profile: `n/a`.

## 2. The areas, in parallel

| Area | From |
|---|---|
| Code | `code-reviewer` on the last 20 commits |
| Dead code | `dead-code-finder` on what `dead-code-scan` left open |
| Security | `security-auditor`: access and data edges |
| Speed | `performance-optimizer`: hot paths, from logs when linked |
| Packages | `dependency-auditor`: vulnerable, unused, twice, behind; before a release or a purchase, `/dependency-vuln-check` |
| Docs | `doc-writer`: `ai/status.md` with no `Updated:`, or older than 30 days, fails |
| API, screens, schema | `api-reviewer`, `ui-reviewer`, `schema-reviewer`, for the parts the repo has |
| Debt | the header of `ai/debt-ledger.md`, when `debt-ledger` keeps one: quoted, never counted again |
| Audits, newest in `ai/audits/<date>-*.md` | `-quality` (`/quality-audit`), and when their pack is installed `-tests` (`/test-audit`), `-business` (`/audit-business`), `-security` (`/security-audit`), `-perf` (`/perf-audit`) |

**Audits are read, never re-run:** `NO-GO` RED, `GO-UNVERIFIED` AMBER with its open rows named, `GO` GREEN; none, or older than 30 days, AMBER: `not audited: run /<command>`.

**An agent or pack that is not installed, or did not return, is `UNREVIEWED(<axis>)`**, with the pack that brings it (`/setup-project --include=<pack>`), and the check is INCOMPLETE. Never grade it yourself and never print GREEN for it. Two agents, one fault: one line.

## 3. The verdict

RED: a blocker. AMBER: warnings. GREEN: looked, nothing. The whole is the worst area.

Write `ai/audits/<YYYY-MM-DD>-health-check.md`, a line in `ai/status.md` § Recent Changes and one in `ai/dynamic/changelog.md`; code that breaks a rule also goes to `ai/dynamic/drift-log.md`. The same finding week after week: one line in `ai/dynamic/learned-patterns.md`. RED three times with no progress: propose an ADR.

```
Health: RED · order-api · 2026-04-24
Checks: lint PASS · types PASS · build PASS · tests 245/245, coverage 84% lines (pnpm test --run --coverage) · Anchors FAIL 12 stale
RED    Security  no access check on GET /admin/export
RED    Quality   NO-GO, 1 blocker (ai/audits/2026-04-18-quality.md)
AMBER  Speed     one query per order in listOrders()
AMBER  Tests     not audited: run /test-audit
GREEN  Docs

## What to do next
MUST FIX
1. src/admin/export.controller.ts:18  no access check. Fix: the admin guard. Verify: a test gets 401; Security turns GREEN.
SHOULD FIX
2. src/invoices/statement.ts:24  a query per order. Fix: load customers in the list query.
OPTIONAL
3. 3 unused exports: confirm with dead-code-scan, then delete.
Then: run /check-health again, and /learn-from-task.
```

`## What to do next` is always last: one numbered list, RED first, then AMBER, then nits ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). All GREEN: one line. To put it on the board: `/task add ai/audits/<YYYY-MM-DD>-health-check.md`.
