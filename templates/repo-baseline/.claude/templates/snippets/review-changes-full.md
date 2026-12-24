---
purpose: What /review-changes needs only sometimes, which is the whole panel, the files that are not product code, and the review inside a run record. The command's page names the one section to open.
---

# /review-changes: the rare cases

Read the section the page named, and no other.

## The panel

Runs on `--full` or on a person's word. Every reader whose kind of file the diff touches goes in one message, beside
`code-reviewer`, with the same brief (the page, § 5). A skill is run here, an agent is sent; do not swap them.

| The diff touches | Agents | Skills and commands |
|---|---|---|
| server code | `api-reviewer` | |
| an entity, a repository, raw SQL | `schema-reviewer`, `query-optimizer` | |
| a migration | `schema-reviewer` | `/migration-review` (database pack, when installed) |
| a screen | `ui-reviewer`, `design-system-guardian`, and one for access: `ux-reviewer` with the ui-ux pack, else `accessibility-auditor` | `a11y-scan` on the changed routes |
| a locale file, text a user reads | `i18n-auditor` | |
| sign-in, permission, token, session, crypto | `security-auditor`, `auth-reviewer` | |
| tenant data, in a multi-tenant project | `tenant-isolation-reviewer` | |
| an API contract file | | `api-snapshot` |
| tests | `test-reviewer`, which grades the rows | first `test-integrity.py` and `oracle-check.py` (`.claude/scripts/`), then the four test detectors of the page |
| a webhook, an event, a queue consumer | `resilience-reviewer` (signature, repeated delivery) | |
| logs, metrics, traces | `observability-reviewer` | |
| a hot path | `performance-optimizer` | `n-plus-one-scan` |
| a new package | `security-auditor` | `deps-audit` |
| a prompt or a model call | `security-auditor` with `lens: .claude/lenses/ai-review.md` | |

Then the domains. For each one marked applied in `.claude/_domain-coverage-report.md` whose code the diff touches, send its
`reviewer` (`~/.claude/templates/domains/<d>/_version.json`, or its `fallback` when that pack is not installed) with
`lens: .claude/lenses/<d>-review.md`. One dispatch per reader carries all its lenses. `BLOCKED(lens missing)` makes the domain
`UNREVIEWED(<d>)`.

Each brief names the `ai/patterns/` file of its area when the project has it: `api-contract`, `error-handling`,
`api-versioning`; `indexing-strategy`, `migrations`, `zero-downtime-deploys`; `rendering-strategy`, `design-systems`; `i18n`, `rtl`;
`auth-flow`, `zero-trust`; `test-strategy`, `test-doubles`; `prompt-builder`, `ai-cost-tracking`; `webhook-flow`, `saga`, `outbox`,
`idempotency`; `structured-logging`, `metrics`, `tracing`. One that is absent is named `not installed`.

Every detector whose signal the page lists runs, whatever the size. An outbound call is also asked for a timeout, a bounded retry, a
breaker and a log line; a permission change for a test of the refused user.

A defect class that comes back a third time is worth a rule: say so in `What to do next`, with `/learn-from-task`.

## Files that are not product code

The detectors run first; on `--full` the judge then grades their rows. Without `--full`, their rows go into the
`code-reviewer` brief. Without the pack, the axis is `UNREVIEWED(<axis>)` (k8s, ci, iac, ai) and the review ends `INCOMPLETE`.

| Kind | Detectors | Judge |
|---|---|---|
| Dockerfile, compose | `container-build-scan` (devops) | |
| Kubernetes, Helm | `k8s-render-scan` first, one render per environment, each object with its source `file:line`; then over that render `k8s-availability-scan`, `k8s-wiring-scan`, `k8s-api-version-scan` (infrastructure) | `k8s-reviewer` |
| workflow, pipeline | `pipeline-integrity-scan` (devops); `ci-security-scan` (security), whose rows stay security's; `suite-execution-scan` (testing) when it runs or gates tests | `ci-reviewer`; `deployment-engineer` for release, deploy, image and compose rows |
| Terraform | `iac-state-scan`, `iac-lifecycle-scan` (infrastructure) | `infra-reviewer` |
| prompt, model call | `llm-trust-scan` (security) | `security-auditor` with `lens: .claude/lenses/ai-review.md` |

## Under a run record

The full path of `/task` gives `card=` and `record=`; another command may give `run_id`.

- Who reads is decided by the one review rule ([`card-run-record.md`](card-run-record.md) § 5). The page's table and § *The panel* add to it and never go below it.
- You still write nothing. List every finding as a line of `review.md`, `- F<n> · <severity> · <finding> · open`, under a
  `## <agent>` heading for each reader. The command that sent you writes them into `record=` as `F<round>.<n>` and gives each its outcome.
- With a `run_id`, or a new `ai/runs/<YYYYMMDD>-review-<branch-slug>-<4hex>/`, each reader ends with its `refract/findings/v1` object, which
  `persist-review.sh` records, and `@verifier` in mode `refute` leaves `verdict-refute.json`. The review gate reads both.
- The verifier's brief ([`delegation-brief.md`](delegation-brief.md)) names the candidate files and the diff, never a reader's
  prose. Confirmed is posted. Unconfirmed is a question with its probe. Pre-existing is listed. Hardening and refuted are counted.
