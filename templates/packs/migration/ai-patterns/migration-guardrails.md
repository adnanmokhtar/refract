---
name: migration-guardrails
description: "Pattern: what a port must carry at each tier, the thirteen halts, the closure verbs, the stage gates before each traffic step, who approves a heavy row, and the named mistakes with the check that catches each."
kind: ai-pattern
pack: migration
---

# Pattern: Migration guardrails

> **Hard rule.** The code change is the deliverable; a paper that enables no code change is waste. The tier decides which papers a gate asks for. It never lowers what is checked in the code.

**Use it** on every port, phase, gate and audit. Commands point here instead of repeating it. An absent artifact at the row's tier refuses that row. A verdict that names a mistake uses a name from this page, or says plainly what happened.

> **Project-specific block** (Phase 4.6 fills it from `ai/migration/_v2-anchors.md` and `.claude/_extracted-codebase.md`)
>
> - **V1 root, V2 root, parity-test root, cutover mechanism**: `<extracted>`
> - **`v1_status`**: `<extracted>` (default `production-stable`)

## V1's status

- `production-stable` (default) and `frozen`: V1's source is the oracle; halts about V1 changing do not fire, and types may come from V1's source instead of samples (cite the lines).
- `actively-developed`: the oracle is `v1_reference_commit`; later V1 changes wait for `/migration-sync`.
- `reference`: the port is finished. The product's spec and today's V2 decide; nothing is changed back toward V1.

## Tiers

The audit sets it, on the ledger row, with one sentence naming the trigger or its absence.

- **trivial** (default): none of the below.
- **standard:** a P1 gap, one API answer that differs, or a V2 file under half the size of a V1 file of 200 lines or more.
- **heavy:** any P0, another repo needed, a contract break, a write path that changes stored data, money, sign-in, permission or tenant scope, a shop's public pages, or `--heavy`.

**Changing it:** `/migration-promote-tier <id> <tier>`. Up needs no reason and brings the missing papers. Down needs `--reason=`, and is forbidden when the audit found a P0, a cross-repo need, a contract break or a changed write path. One line goes to `ai/migration/_history.md`.

## Required artifacts per feature

| Artifact | Trivial | Standard | Heavy |
|---|---|---|---|
| Audit `ai/migration/audits/<f>.md` | yes; every axis with a gap listed row by row | yes | every axis listed |
| Mapping `ai/migration/mapping/<f>.md`, V1 thing → V2 shared thing, before code | yes | yes | adds "behaviour change" |
| Samples `ai/migration/api-samples/<f>/*.json` | when it touches the service layer | same | same |
| Ledger row, `gaps_in` = `gaps_closed` | yes | yes | yes |
| Contract `ai/migration/contracts/<f>.md` | no | Inputs, Outputs, Known V1 bugs | all nine sections |
| Plan `ai/migration/plans/<f>.md` | no | one page | full |
| Parity tests with `tolerance.yaml` covering every output field | the project's own tests | 10 or more cases | 30 or more cases, or replay |
| `ai/migration/perf-decisions/<f>.md` | no | in the plan | yes |
| `ai/runbooks/migration-rollback-<f>.md` | no | no | yes |

A green suite at any tier runs the V1-pinned tests unchanged.

## The thirteen halts

Every tier: 3, 6, 7, 9 to 13. Standard adds 1, 2, 4. Heavy: all.

1. **Contract** missing, lacks a section of its tier, a citation does not resolve at the pin, or its pin differs from the ledger's.
2. **Parity tests** missing or thin: an output field without a tolerance, or a happy path, error, edge or business rule without a case. Thirty counts files, not reach: heavy also lists the V1 branches no case reaches (V387).
3. **Parity tests not green, or not proof.** Green against the V1 pin on this commit; no pinned test, golden or tolerance edited, skipped or re-recorded; no new skip; line coverage down 5 points at most (V386); the suite really ran in CI (V388).
4. **Plan** missing, or not what was built.
5. **Speed decisions** missing: a candidate unclassified, an applied one without before and after numbers or that changes behaviour.
6. **V1 modified** in the port, beyond cutover wiring that only adds.
7. **Ledger drift:** the row is not updated in the same PR, a field its state needs is empty, or the pins differ.
8. **Rollback runbook** missing its mechanism, steps per stage or on-call. For moved data: the way back and the point of no return.
9. **Scope creep:** more than one ledger row, or files outside the feature.
10. **Rollback untested** in staging in the last 7 days, before a traffic step.
11. **Dead V1 code in the queue.** No caller on all six axes: app source, other features' tests, schedules and workers, route registration, deploy config, 90 days of telemetry (`n/a` when there is none). Count with `~/.claude/scripts/migration-reachability.sh --compute <feature> --symbol=<name> --v1-root=<dir>` and save the table in `ai/migration/reachability/<f>.md`. A documented public endpoint is alive. A flag that has been off for 90 days is dead; on for one tenant is alive. All dead: do not port; `status: deprecated`, `deprecation_reason: dead-v1-no-callers`. Override: `--include-dead` with `caller_evidence: <path:line>`.
12. **A screen row without its states.** `v1_states`, `v2_states` and `gap`, one item per state: idle, loading, opened, single result, empty, error, hover, disabled, each branch.
13. **A module or tabbed page without its navigation inventory** (Section 0, `@parity-auditor`): the routes of both sides, then each leaf opened for tabs. A V1 tab folded into another V2 tab is drift. 13a: tabs built at run time are listed from their data source.

## Closure verbs

`code-edit` (V2 changes to match V1) is the answer to every gap; never ask about wording, order, padding, locale keys or V2 extras. Extras are removed unless an ADR keeps them. A guarantee V1 has and V2 lost (unique key, foreign key, NOT NULL, CHECK, guard, tenant scope) is P0 `code-edit` at every tier.

- `keep-v2-per-adr`: an accepted ADR names the difference **and** the row has `changes_baseline`. Look in `ai/decisions/` before you flag anything.
- `regressed`: the fix broke an axis, or a new V2 file follows V1's structure. The row stays open.
- `user-decision`, only when:
  1. the fix needs another repo or an API change;
  2. V1 has a security, privacy or legal fault that V2 fixed;
  3. V1 cannot be determined: no file, no caller, signs that contradict;
  4. V1 lacks a guarantee the baseline requires. The user decides how, not whether.

An ADR records a break the user chose, in their words (`user_decision_quote`). It never excuses a difference the agent preferred.

## Stage gates

**A. Before shadow:** the halts of the row's tier.
**B. Shadow to canary:** `shadow_min_days` done; mismatches at 0.1% or less for 7 days in a row; every kind of mismatch explained and fixed or recorded; latency, errors and database load within tolerance; the comparator reported one planted mismatch per tolerance key (V385); the shadow cannot write, mail or charge.
**C. Each canary step (1, 10, 50, 100%):** 24 hours; V2's error rate and p95 at most 1.5 times V1's at the same load; no business figure down beyond the plan; no customer issue from a parity gap; rollback tested again when a step lasts over 7 days; the write flip fenced (V381).
**D. Deleting V1:** no V1 traffic for 14 days; no reference in any schedule, consumer, admin tool, deploy script or runbook, and `git grep` finds fixtures only; the notice period over; a V1 backup with its restore path; the point of no return signed by name.

A stage result that did not run is NOT-RUN, never a pass. Solo and live runs may halt a stage; they never pass one.

## Who approves a heavy row

The run finishes the work, sets `status: pending-review` (never `done`), writes `ai/migration/halts/<id>-pending-review.md` (who, what to check, how to approve) and goes on to the next row. The reviewer writes `reviewer_approval: <name>@<iso>`; the next `/migration-gate` turns it into `done`. The reviewer is `--reviewer=`, else `CODEOWNERS`, else `default_reviewer`; none: halt the row. After 7 days `/migration-status --blockers` shows it. Nothing passes by itself, and the porter never approves its own row.

## When V2's conventions move

The scan compares `_extracted-idioms.md`, `ai/architecture.md` and `ai/conventions.md` with the last scan. Changed: it lists the rows that cite them; run `/migration-recheck <area>` or `/migration-replan --include-drifted`. A `done` row reopens only when the change really reaches its port.

## What every run ends with

- `Not validated:` each check that could not run, and the command that would.
- `Risks:` what may still differ from V1, and who would feel it.
- `Revert:` the one step that takes it back.

"Done" means V2 matches V1, not that the plan was carried out. A summary, an old audit or a "fully migrated" label is never proof.

## Named mistakes

| Name | What it looks like | What catches it |
|---|---|---|
| Transposition Trap | V1's files or structure copied into V2 | `check_v2_structure` |
| Reinvented Wrapper | custom markup or a helper where a shared one exists | `check_v2_mapping_doc`, `check_v2_structure` |
| Guessed Type | fields named from a V1 caller, not from its serializer or a sample | `check_api_response_sample` |
| Silent Catch | an empty or quiet catch; a recovered one logs at `warn` (`THR-LOG-LEVEL`) | `check_v2_structure` |
| Wrong Lifecycle Hook on Nested Child | a page-level hook on a child, so it never loads | `check_v2_structure`, `check_lifecycle_keepalive` |
| Misplaced Locale Key | a key that resolves nowhere, shown as text | `check_i18n_locale_parity` |
| Consumer Compensation | a consumer renames fields to hide a provider gap; halt the row on the provider instead | review |
| Permission-gate Drop | an action without V1's gate | `check_permission_gate_divergence` |
| Default-true Prop | a handler removed, the button still shown; set `show-*` and `can-*` to false | Section 0, UI affordances |
| Hand-waved Query Param | `&...`, `etc.`, `N+ items` in place of a list | `check_audit` |
| Optimistic Form Field Match | "fields identical" with no list | `check_per_axis_enumeration` |
| Trusted Summary | another agent's "looks identical" repeated as proof | citations on both sides |
| Buried Perf Improvement | a faster query that changes order, nulls or ids | halt 5 |
| Bundled Cutover | port, redesign and features in one PR | halt 9 |
| Stale Oracle | V1 moves while tests pass | the pin |
| Silent Break | output, error or effect changed and not said | `/compare-v1` |
| Test-by-Test Port | V1's unit tests copied; production cases missed | replay |
| Eternal Shadow | shadow with no end date | `/migration-status` |
| V1 Deletion Sprint | many V1 modules deleted at once; a schedule still calls one | stage D |
| Zombie Port | dead V1 code ported | halt 11 |
| Auto-import Trip | tests fail on helpers only the build imports | the test config copies the build's plugins |
