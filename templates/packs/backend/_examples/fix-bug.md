---
description: Comprehensive orchestration for a bug fix. Gathers context via skills, investigates root cause, writes failing test first, fixes, verifies, scans for similar bugs, reviews with domain-appropriate agents, and updates telemetry if the bug went undetected.
---

<!-- generated-from: templates/packs/backend/commands/fix-bug.md
     Faithful seed copy of the backend /fix-bug command (literal-copy fallback for
     /setup-project Phase 4.2-AUTHOR when extraction has no signal). REGENERATE whenever the command
     changes — part of the pack sync chain. Do not hand-edit; edit the command and re-copy. -->

# /fix-bug

Bugs are undersold in reports. This flow prevents "fixed" bugs from reappearing and catches their siblings.

> **This is the backend-pack enriched superset** of the universal baseline (`templates/repo-baseline/.claude/commands/fix-bug.md`). It inherits the two non-negotiable invariants in [`templates/snippets/fix-bug-core.md`](../../../snippets/fix-bug-core.md) — **failing-test-first** and the **similar-bugs ledger** — and ADDS telemetry-gap check, signal-aware reviewer cascade, postmortems, and a **new-dependency gate**. It never relaxes the baseline.
>
> **`--plan`**: honours the universal handoff flag — see [`templates/snippets/plan-flag.md`](../../../snippets/plan-flag.md).
>
> **`--fast`** (emergency hotfix, typed by the person when production is down): a `hotfix/<slug>` branch cut from the production branch; a one-line brief whose wait is skipped unless it has an open question; one failing critical-path test before the fix; a minimal fix (about 50 lines at most, else this is not a hotfix); the similar-bugs scan deferred to a mandatory follow-up ticket filed before the PR merges.
>
> **`--resume=<run-id>`** (from `/task` after a parked card was answered, or from a plan's last Step): continue that run in its worktree, at the first step whose marker is missing:
> - `ai/runs/<run-id>/diagnosis.md` (4b);
> - a red run of the new test in `.claude/evidence/test-runs.jsonl`, then a locked `ai/runs/<run-id>/acceptance.json` (4c);
> - a green run of the same test after it (the fix);
> - `ai/runs/<run-id>/verdict.json` (the verifier);
> - the record folder (Phase 5).
>
> Do not study or ask again. Under `/task`, first copy `brief.md` from `record=` into the run folder again and move any pick in it into `decision.md`, so `### Minimal fix` finds the card picked. When the run folder is not there (another machine), start over at Phase 1's first bullet, "Open the run here", with the approved brief. The worktree `/task` cut holds no WIP code (it lives only on `wip/<branch>`), so the new test fails before any fix.

## The Premise (read this first, internalize, do not deviate)

**The bug is real. The fix is small. The pattern almost always exists elsewhere.** A defect reported at site A is a sample, not a population. The same missing null-check, the same forgotten tenant filter, the same un-awaited promise — these cluster. The site that got reported is the one a user happened to hit; siblings B, C, D are silent until they aren't.

**The agent's job is exactly this:**
1. Find the root cause of the reported defect (one sentence, named).
2. Fix it minimally at the reported site — change only what makes the failing test pass.
3. Grep the codebase for the same root-cause pattern, count hits, fix ALL N occurrences in the same diff (or explicitly account for each).

**The agent does NOT:**
- Ship a fix that closes only the reported site while siblings B, C, D remain. **That is the failure mode that causes the same bug to be reported again next month.**
- Refactor adjacent code "while I'm here." One feature per fix run.
- Draft an ADR or investigation doc for a trivial 1-line null-check fix. Trivial-tier is default.
- Ask the user to validate which sites are "really" the same pattern. Grep is the validator; the auditor counts hits. A hit that serves another kind of customer goes through `fix-bug-core.md` § 2.

**Asked once, before any code, as the project's `askPolicy` says** ([`ask-policy.md`](../../../snippets/ask-policy.md) § 4):
- **The brief and its questions** (Phase 1, `study-before-build.md`): is it a bug or a recorded rule, every other place with the same behaviour, existing records, conflicts. The brief is approved before the fix, and nothing in it is assumed.

**On top of the brief, only these reach the person** (asked, or parked with their piece under `midRun: park`):
- The root cause sits in a shared utility / library / framework primitive and some caller relies on the old behaviour as a business rule. A ripple that is only technical is fixed at the root, every caller's tests run, and the callers are listed in the summary.
- The fix needs another repo or service (cross-repo blocker — genuinely cannot proceed without external confirmation).
- The bug reveals a missing test class that needs a new tool or dependency — a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 8), picked as `askPolicy` `technical` says. A missing class the project's own tooling can run is added in this change and named in the summary.

That's it: the brief, plus three escalation triggers. Once the brief is approved, the fix, the similar-pattern scan and ALL occurrences fixed land in one diff, with no further questions, and one end-of-run summary.

**Ceremony scales with bug complexity, not bug presence.** Trivial-tier (1 site, 1-line fix) ships via "fix + test" with no plan, no ADR, no investigation doc. The full investigation-then-plan-then-fix-then-ADR ceremony described below is opt-in for heavy-tier (library-level pattern, race condition, security implication, data-loss).

## Closure-verb table (bug complexity → ceremony)

| Tier | Triggers | Required artifacts | Skipped artifacts |
|---|---|---|---|
| **Trivial** (default) | 1 site, 1-line fix, root-cause obvious from the stack trace | failing test → fix → test passes | plan, ADR, investigation doc, postmortem |
| **Standard** | ≥2 sites of same pattern OR fix touches ≥3 lines OR root-cause requires reading 2+ files | + similar-bugs scan with `N_found == N_fixed` ledger; + 1-paragraph "what was wrong" note in PR | ADR, investigation doc (unless new pattern) |
| **Heavy** | library-level pattern, race condition, security implication, data-loss, prod-affecting outage | + ADR if introducing new defensive pattern; + investigation doc; + the extra lenses the signal fires (security, resilience, business); + postmortem if prod-affecting | — (full ceremony) |

The standards gate's Step 1b security and performance reviews are not part of this ceremony: they run at every tier, Trivial included, whenever the diff triggers them (§ Standards gate).

**Review is not ceremony either.** `code-reviewer` and `test-reviewer` run at every tier, Trivial included (§ Review). Under `/task` the one review rule holds — [`card-run-record.md`](../../../snippets/card-run-record.md) § 5: one round of the panel with the reviewer of every area the diff touches, then one reader of the fixes; a small card is read by `code-reviewer` beside its risky areas' reviewers — and the tier table never removes a reviewer. Trivial skips only the design read.

Trivial-tier is the default. Promote to Standard or Heavy only when a trigger actually fires. Bundling a 1-line null-check fix into the heavy ceremony is the same anti-pattern as shipping a fix that ignores siblings — both waste the run.

## Standards gate (all tiers)

Run [`templates/snippets/standards-gate.md`](../../../snippets/standards-gate.md) with the baseline for `PROJECT_KIND` (`backend-api`, `web`, both halves for `mixed`), plus `data` when the fix touches an entity, migration, query, repository, or a route that reaches the database. Its Step 1b security and performance reviews run at every tier, the trivial one included, whenever the diff triggers them. A fix fires the rows for what it touches, and `QG-2` always. Two things are specific to bugs:

- **When the bug is a baseline violation, the fix is the baseline mechanism.** A duplicate email is fixed by the unique constraint (`DATA-1`) plus the conflict mapping (`DATA-2`), not by a check-then-insert; a hung request by a timeout (`RES-3`), not a longer one.
- **The similar-bugs scan searches for the violated row, not only the expression.** Every other natural key without a unique constraint, every other client without a timeout — fixed, explained or ticketed, under the same `N_found` accounting.

## Phases applied

All 7 (Understand → Organize → Retrieve → Generate → Update → Validate → Improve), with Phase 4 = TDD (failing test first, then fix).

## Invariants

- **Regression test is NOT optional.**
- **Root cause, not symptom.**
- **Similar-bug scan** — one bug is often N bugs.
- **Observability gap check** — was this detectable? If not, fix the gap.
- **New dependency in a bug fix is a smell** — a fix that pulls in a package the project doesn't already use halts for a dependency review (maintenance / license / supply-chain) before install; first confirm the root cause can't be closed with an existing primitive. No silent dep additions. See Phase 4 § Minimal fix.
- **Zero placeholders** in test / fix.

## When to use / NOT to use

- USE: a defect (incorrect behavior, error, regression).
- USE: when symptom + reproduction available (or extractable).
- NOT: feature work disguised as a bug → use `/add-feature`.
- NOT: pure refactor → use `/refactor`.

## Phase 1 — Understand (the bug)

### Intent gate (mandatory pre-step)

Parse the user's description for keywords that indicate a different command is the right choice. `/fix-bug` is for INCORRECT BEHAVIOR — wrong output, crash, error, regression. NOT for visual polish, enhancement, or new features.

**Universal keyword routing** (add / enhance / audit / …): see [`templates/snippets/intent-gate-skeleton.md`](../../../snippets/intent-gate-skeleton.md).

| User description contains | Right command | Action |
|---|---|---|
| "broken" / "crash" / "error" / "wrong output" / "regression" / "doesn't work" — actual bug | `/fix-bug` (this command) | Proceed |

If ambiguous: "is this incorrect behavior, or a quality / enhancement task?" is the first question in the brief (Phase 1, below), asked with the others before any code. Route on the answer.

If user insists on `/fix-bug` for a non-bug task, proceed but flag in the run summary that a redirect was suggested but overridden.

### Standard inputs

One consolidated question if info missing:
- Exact symptom.
- Steps to reproduce.
- Expected vs actual.
- Environment (dev / staging / prod) + timestamp.
- Correlation id / trace id / user id / tenant id if available.
- Severity — is prod burning right now?

State the success criteria: failing regression test in place, fix applied, similar bugs scanned, telemetry gap closed.

### Is it a bug? Then the brief (before any code)
- **Open the run here.** Run id `<YYYYMMDD>-<slug>-<4hex>`; create `ai/runs/<run-id>/`. Under
  `/task` (`brief=approved`, `record=<folder>`), copy `brief.md` and `study.md` from the record
  folder into the run and go to Phase 2. The card was studied and approved, and `/task` has
  already settled whether it is a bug. Under `/task`, keep the card's run record in `record=` as
  you go ([`card-run-record.md`](../../../snippets/card-run-record.md)): `run.json` with the tier
  from the closure-verb table (`trivial`, `standard`, `heavy`) and its reason, the `dispatch` from
  `brief.md`'s last `dispatched:` line, each stage as it ends — `red` with its `cmd` once 4c's
  red run is recorded, before any line of the fix, and the verifier's PASS in
  `ai/runs/<run_id>/verdict.json` before the last `review` (card-run-record.md § 8) — every reviewer with its
  stamped review: the reviewer's own output as `persist-review.sh` stamps it under `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (the reviewer is dispatched with the Agent tool, briefed with the run's `run_id`, and ends with its `refract/findings/v1` object), read there by the closure check, every finding of it a line of
  `review.md`; the `run_id` and each stage's `head` in `run.json`. On a resume (`--resume=<run-id>` or `resume=1`) the command appends to the record — new stages, new findings, a new `review` stage after a fix — and never reopens or rewrites what is there. Its other files: `design.md` and `review.md` as below.
- **Study the area** with [`study-before-build.md`](../../../snippets/study-before-build.md)
  § 0–6:
  - the rules of the area (§ 1, read from the code where `ai/business-rules.md` has no section);
  - the precedent;
  - every other screen, portal or role with the same behaviour ("fix it in all of them?");
  - **every site with the same cause**: run the similar-bugs search below now, so the brief lists
    them;
  - existing records or new only;
  - conflicts with today's rules.

  Write `brief.md` and `study.md` into the run folder.
- **Check the expected behaviour against the rules.**
  - **Only a recorded rule** in `ai/business-rules.md` makes today's behaviour intended, so not a
    bug. Say so, quote the rule, and ask "keep it, or change it?". Changing it is a change request
    (`/add-feature`). Status: `NOT A BUG — <rule>`.
  - **A guard or condition the code enforces that no recorded rule covers** may be deliberate. Ask
    "intended?" in the brief; never decide it alone.
- **The brief** (§ 6): the cause when it is already known, what will change and where, every site
  with the same cause, what stays, how to test, and the questions. Run directly by a person:
  print it and wait for its questions, and under `askPolicy` `plan: approve` for the OK, per § 7. An answer that adds work needs the revised brief
  approved. An open question is asked, never assumed. Only `--fast`, typed by the person, skips
  the wait, and only when the brief has no open question.

## Phase 2 — Organize (plan the fix)

Plan steps:
1. Reproduce locally (or mark intermittent).
2. Investigate (bug-investigator) for root cause.
3. Consult patterns matching the bug area.
4. Similar-bugs scan (blast radius).
5. Failing test first (TDD).
6. Minimal fix.
7. Verify + similar-bug fixes.
8. Observability gap check.
9. Review (parallel, signal-aware).
10. Document.

If prod is burning: shorten Phase 2 to "stabilize first, then proper flow on follow-up." Note that as a follow-up. The one-line brief still comes first, and its wait is skipped only under `--fast`, typed by the person, with no open question in the brief.

## Phase 3 — Retrieve (read the right context)

ALWAYS (the universal pre-flight): see [`templates/snippets/phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md).

**MUST read** [`templates/governance/core-discipline.md`](../../../governance/core-discipline.md) before generating code.

Also read **all** `.claude/rules/` applicable to this bug.

CONTEXT-GATHERING SKILLS:

**If correlation id / timestamp**:
- `/log-tail correlation:<id>` OR `/log-tail error` + filter by time.
- Read logs end-to-end before theorizing.

**If HTTP endpoint**:
- `/trace-flow <endpoint>` for the call chain.

**If DB-related**:
- `schema-diff` if drift suspected.
- Check recent migrations.

**If performance**:
- `profile-endpoint` on the affected endpoint.
- `n-plus-one-scan` on the affected module (database pack, when installed).

**If "works on my machine" / works in one environment but not another** (the bug reproduces in staging or prod but not locally, or vice versa; a route 500s on boot; a feature is silently disabled):
- `env-diff` between the two environments' key sets FIRST, before reading the handler. Config drift — a required key MISSING in one environment, an ORPHAN left behind by a rename, or a key present but UNVALIDATED by the schema — presents as a code bug and is not one. The skill reports **keys only, never values**.
- Only after env-diff comes back clean is the handler the suspect. Debugging a handler that never received its config is how an afternoon disappears.

PATTERN CONSULTATION (per bug area):

| Bug area | Patterns to read |
|---|---|
| DB / query | `indexing-strategy.md`, `migrations.md`, `caching-strategy.md` |
| Cache invalidation | `caching-strategy.md` |
| Tenant leak | `multi-tenancy.md`, `tenant-isolation.md` |
| Webhook double-processing | `idempotency.md`, `outbox.md` |
| Retry amplification | `idempotency.md`, `circuit-breaker.md` |
| Auth bypass / IDOR | `auth-flow.md`, `zero-trust.md` |
| Memory / perf | `caching-strategy.md` + profile tooling |
| Race condition | `idempotency.md`, `saga.md` |
| Test flake | `test-doubles.md`, `test-strategy.md` |
| AI output bad | `prompt-builder.md`, `ai-cost-tracking.md` |
| SSR hydration | `ssr-safety.md`, `rendering-strategy.md` |
| Deploy regression | `zero-downtime-deploys.md`, `api-versioning.md` |

Read each from `ai/patterns/` (`.claude/references/` for a `refs` row) **when present**: a pattern ships with its pack or domain (`prompt-builder.md` with the ai domain, `zero-downtime-deploys.md` with infrastructure), so an absent file is named in the run's notes as `not installed`, never passed over as read.


EXISTING CODE:
- The file(s) where the bug lives, end-to-end.
- One sibling that does the same thing correctly (reference for fix shape).

## Phase 4 — Generate (reproduce, investigate, test-first, fix)

### Reproduce locally

- Trigger in dev if reproducible.
- If not: mark "intermittent", proceed with caution. Heisenbugs demand evidence.

### Investigate (bug-investigator)

Write the diagnosis (root cause, the site, the evidence) to `ai/runs/<run-id>/diagnosis.md`, so a parked or planned run can resume from it.

Dispatch `bug-investigator` with bug description + logs from Phase 3 + trace from Phase 3 + recent commits.

Output: symptom → reproducer → ROOT CAUSE (one sentence) → call chain → why tests didn't catch it → fix plan → similar-bugs-to-check list.

**Root cause named before proceeding.**

### Similar-bugs scan (mechanical halt — analogue of RE-DETECT)

**This step is mandatory at standard-tier and above. Skipping it is the failure mode that ships partial fixes and gets the same bug re-reported next month.**

It runs twice. First in the study (Phase 1), for the pattern the report already shows, so the brief lists those sites. Then here, after the reported-site fix, for the root-cause pattern diagnosis found. A site with the same literal expression is the same bug: fixed and listed, with no new question. A broader or different fix is a question (`study-before-build.md` § 3).

After fixing the reported site, the auditor:

1. **Greps the codebase for the root-cause pattern** — the actual buggy expression, not a vague concept. When the root cause is a backend correctness class, the grep **is the owning detector's pre-flight block for that §**, run on `"${ROOTS[@]}"` with its read step — `validation-boundary-scan` §1–§9, `edge-error-scan` §1–§8, `http-contract-scan` §1–§13, `wire-format-scan` §1–§8, `job-lifecycle-scan` §1–§7, `state-transition-scan` §1–§2 (the class → § table is in `@bug-investigator` § Similar-bugs scan). Those blocks carry paired good/bad samples and decoy rules; a one-off line grep asked a block question returns the wrong count. Outside those classes, write the literal pattern yourself. Either way the search names the project's real roots — `ROOTS` is an array (`ROOTS=(apps/api/src)`), never a guessed `src/modules/` (a missing directory makes `rg` exit 2, which reads as zero hits):

   ```bash
   # e.g. "a PATCH wrote NULL into a NOT NULL column through @IsOptional": the first count; validation-boundary-scan §5's pre-flight and read step decide N_found
   rg -n --pcre2 '@IsOptional\(\)' -g '*.dto.ts' -g '!**/*.spec.ts' "${ROOTS[@]}"
   # for each hit: does the use case guard `!= null`, and is the column nullable?
   ```

1b. **Walks the places of the thing, at every tier.** Every list, filter, report, print, export, log and portal that shows or counts what the bug is about ([`study-before-build.md`](../../../snippets/study-before-build.md) § 2b lists them) is checked for the same wrong behaviour. A place that does the same wrong thing is a hit, whatever its code looks like: the reported screen is one example of the class, not its scope. MEASURED on a live product: a new kind of record, fixed on the screen it was reported on, still fell into the generic bucket in a report, a list filter, a log and an export, and needed a second fix the same day. A sibling whose behaviour depends on outside data (a provider's answer, a store's catalogue) is measured against that data, never judged by reading its code (`fix-bug-core.md` § 2).

2. **Counts hits.** Record `N_found = <count>` in the PR description — for a detector-owned class, the candidates that survived the detector's read step, with the § that produced them.

3. **Each hit gets one of three closure verbs:**
   - **(a) fixed in this PR** (preferred default) — the same fix applied to the sibling site.
   - **(b) explained as intentionally different** — 1-line rationale: "this hit is intentionally different because X" (e.g., "internal admin tool, no tenant context", "called only from migration script with explicit super-tenant"). Explicit, not implicit.
   - **(c) escalated as a follow-up ticket** — link the ticket id; row out of scope for this PR but tracked.

4. **PR refuses merge if `N_found != N_fixed + N_explained + N_followup`.** The reviewer halts merge on count mismatch. No silent advance. The validator reads `N_found`, `N_fixed`, `N_explained`, `N_followup` from the PR description; missing or mismatched fields HALT.

5. **RE-DETECT after the fix.** Re-run the same pre-flight block and read step on `"${ROOTS[@]}"`: every fixed site must drop out, and any hit that was not in the first run (a sibling the fix created or moved) joins `N_found` before merge.

**Trivial-tier opt-out:** if the closure-verb table places this fix at trivial (1 site, 1-line fix, root-cause obvious), the scan is a quick `rg` plus the places walk (1b) confirming `N_found == 1`; no ledger required. One site is what the walk finds, not what the diff looks like. The mechanical halt activates the moment a second hit appears — at which point the row promotes to standard-tier.

Plan the fix accordingly — sometimes a broader fix, sometimes just this file + tickets for others, sometimes a mix. A broader fix than the approved brief names is a question back to the person, asked before it is built. Whichever path, every hit is accounted for.

### Failing test FIRST

Dispatch `test-engineer` with the root cause + a spec for a test that REPRODUCES the bug.

Requirements:
- **The test's cases come from the class's variant list**, not from the one input that was reported: for a backend class, the oracle the detector § cites in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Backend (V328–V357 — e.g. V342 for `null` and defaults, V345 for the failure-class matrix, V338 for output drift) lists the variants a fix must close; the test covers each that applies.
- **It runs through the real bootstrap** — the project's own `main.ts` / app factory with its global pipe, filters, interceptors and adapter — never a test-only `new ValidationPipe()` or a hand-built filter: a test that builds its own wiring proves nothing about production.
- Test currently FAILS (confirms it catches the bug).
- Deterministic (no sleep, seeded randomness, fake time).
- Right level (unit if pure logic; integration if DB; e2e if HTTP).

**Don't proceed until the test reliably fails.**

### Minimal fix

- **Under `/task`, above Trivial, the fix is read before it is written.** The diagnosis, every site of the similar-bugs ledger, the fix's shape and where its guard lives go into `record=`'s `design.md`, and `@plan-critic` (delivery pack) reads it before the first production line, its output stamped by `persist-review.sh` ([`card-run-record.md`](../../../snippets/card-run-record.md) § 6).
- Change only what's needed to make the test pass.
- No incidental cleanup / refactor. File separately.
- Match existing code style exactly.
- **No new dependency without a gate.** If the minimal fix appears to need a package the project doesn't already use, STOP — a bug fix that grows the dependency tree is almost always the wrong shape. Re-confirm the root cause can't be fixed with an existing primitive / stdlib; if the dep is genuinely required, run a dependency review (dispatch `security-auditor`: maintenance / license / size / supply-chain; not installed → record those facts with the command that produced each and report `UNREVIEWED(dependency)`, INCOMPLETE) and record it in the PR and an ADR (`decide-before-change.md` § 9: a dependency is a moving part). The choice is put as a decision card first (`.claude/templates/snippets/decide-before-change.md`), and so is anything else the project does not run today (a store, a queue, a cache, a scheduled job): the existing primitive first, the dependency review in the risks, no "leave it" option. The card and the person's pick go to `ai/runs/<run-id>/decision.md`.

## Phase 5 — Update (persist changes to the knowledge base)

> **Under `/task` this phase runs before 4e's reviewers, not after them.** The knowledge files below
> (the failures index, the changelog, a changed rule, a pattern, a decision) are written and
> committed with the fix, so the reviewers judge them with it; a commit after the last `review` stage
> is refused by the closure check ([`card-run-record.md`](../../../snippets/card-run-record.md) § 5). The record
> itself (`brief.md`, `study.md`, `design.md`, `acceptance.md`) goes into `record=`, not into
> `ai/features/`: the card's task file is its committed record.

- **The record** (`study-before-build.md` § 9) — a direct run's, in the project:
  `ai/features/<YYYY-MM-DD>-<slug>/` with:
  - `brief.md` and `study.md`;
  - `design.md` — the cause, and what the fix changed, where and why;
  - `acceptance.md` — the expected behaviour and the regression test that pins it.

  A direct run also appends the `ai/features/_index.md` line. Under `/task`, `/task` appends it.
- **Business rules:** a fix that changes a rule updates `ai/business-rules.md` in place and
  appends to `ai/business-rules-history.md` in the same commit (§ 8).

Prepend to `ai/status.md` Recent Changes:

```
### Bug fix — <short title>
- Symptom: <what users saw>
- Root cause: <one sentence>
- Fix: <one sentence>
- Regression test: <file path>
- Similar bugs elsewhere: <N fixed / 0 / ticket XXX>
- Observability improvement: <metric/alert/span added | none>
```

- Deeper architectural issue? → new ADR.
- New reusable insight? → add to `ai/patterns/` or enhance existing.
- Append one-line summary to `ai/dynamic/changelog.md`.
- If prod-affecting → write postmortem at `ai/audits/<date>-<slug>.md`:
  - Timeline (started, detected, mitigated, resolved).
  - Root cause.
  - Contributing factors.
  - What went well / badly.
  - Action items (each with owner).
  Blameless. Systems, not people.

## Phase 6 — Validate (verify fix + review)

Mandatory:
- Failing test now passes ✓
- The tests the change reaches still pass, at the run's test level ([`test-level.md`](../../../snippets/test-level.md)); the full suite only on the person's word ✓
- Manual reproduction confirms fix ✓
- Similar-bug grep: fixed OR ticketed ✓
- Standards gate closed — every fired row MET or n-a, else INCOMPLETE ✓

Run skills:
- `endpoint-test-method` if endpoint logic changed.
- `coverage-gap` — all branches of the fix tested?
- `schema-diff` if DB involved.
- `n-plus-one-scan` if perf bug (database pack, when installed).

### Observability gap check — which signal closes which gap

The question is not "should we add telemetry" (the answer is always yes and therefore useless). It is
**how did this defect stay invisible**, because each way of staying invisible is closed by a different
instrument, and the wrong instrument costs money without closing anything.

Answer one question — *what would have had to be true for someone to notice?* — and read the row:

| How it stayed invisible | Instrument that closes it | What it costs | Do NOT reach for |
|---|---|---|---|
| The failure was **caught and discarded** — a `catch` that logs nothing, or logs at `debug` | A structured error log at `error` **plus** a counter on that branch. The log makes it diagnosable; the counter makes it alertable. | ~1 log line per occurrence. Free until the branch is hot. | An alert. You cannot alert on a signal that does not exist yet. |
| The failure was **visible per-request but nobody aggregates** — it returned a `500`, and the `500` was one of thousands | An alert on the **rate** (error ratio or budget burn), not the event | Alert-config maintenance + a real paging decision. | Another counter. The counter already exists; nothing reads it. |
| The failure was **inside a call the process cannot see** — a third-party or cross-service hop | A trace span on that call, with the status and the peer recorded | Trace volume, which is why it is sampled. Sample tail-based or the failing request is the one you dropped. | A log line at the call site. It records that you called, not what happened downstream. |
| The failure was **slow, not wrong** — correct output, past the deadline | A latency histogram on that operation, and a deadline it can be compared against | One histogram; cardinality dies on unbounded labels — never label by user, tenant, or id. | An average. A p50 is the number that hides this exact defect. |
| The failure was **only true for one tenant / plan / flag** | One low-cardinality dimension on the metric that already exists, chosen from a **bounded** set | Multiplies series count by the dimension's cardinality — bound it before adding it. | A dimension per id. That is how a metrics bill becomes an incident of its own. |

**Two gaps are not the same gap.** A defect that was both swallowed and unaggregated needs the log,
the counter *and* the alert, and shipping only the alert closes nothing. Name every row that applies.

**No gap is a legitimate answer.** If the failure *was* logged, counted and alerted, and a human saw
it and mis-triaged it, the gap is not instrumentation — it is the runbook or the alert's routing, and
adding a fourth signal makes the next triage harder, not easier. Say so and stop.

Any gap: dispatch `/add-telemetry` *(observability pack, when co-installed)* for the detection
improvement. **A redirect must land somewhere:** that command ships in the observability pack, not
this one. When it is absent, apply the row above inline against the project's existing logger,
metric and tracing primitives (`references/<framework>.md`) and record the instrument added in the PR
— never report a detection gap as closed by a command the project does not have.

### Review (parallel, signal-aware)

**Always** (every tier, Trivial included):
- `code-reviewer`
- `test-reviewer` — does the regression test genuinely catch the bug?

Under `/task`, who reads and how often is the one review rule ([`card-run-record.md`](../../../snippets/card-run-record.md) § 5: one round, then one reader of the fixes), the table below naming each area's reviewer, each one's the reviewer's own output as `persist-review.sh` stamps it under `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (the reviewer is dispatched with the Agent tool, briefed with the run's `run_id`, and ends with its `refract/findings/v1` object), read there by the closure check, and every finding of every reviewer goes into `record=`'s `review.md` with its outcome — `fixed <sha>`, `decided — <reason>` or `asked — <where>`.

**Based on area touched**:
| Touched | Agent |
|---|---|
| Backend logic | `api-reviewer` |
| DB / query | `schema-reviewer`, `query-optimizer` |
| A route, a query or read path, a write, an external call, auth, crypto, permission or tenant code — even in a small fix | `/security-audit --working-tree` (the standards gate's Step 1b security review), which dispatches `security-auditor`, `auth-reviewer` and the other specialists whose signal fired — once, never beside a second `security-auditor` |
| A query, a route that reaches the database, an index or migration, or a request a screen sends — even in a small fix | `performance-optimizer`, as a lens on the diff: the fired baseline rows and the project's own performance rules (`ai/_convention-cheatsheet.md`, `ai/conventions.md`, `.claude/rules/`) |
| Cross-service | `resilience-reviewer` |
| A status transition (a state machine, an order or parcel status) | `workflow-integrity` *(business pack)* |
| Money, stock or a balance | `domain-model-auditor` *(business pack)* |
| A forward action or its inverse (cancel, refund, resend) | `business-auditor` *(business pack)* |
| Telemetry changes | `observability-reviewer` |

**Based on project signals**:
| Signal | Agent |
|---|---|
| Multi-tenant (any DB change) | `tenant-isolation-reviewer` — inside the one `/security-audit --working-tree` run (standards gate Step 1b), never beside it |
| AI code touched | `llm-security-reviewer` — inside the one `/security-audit --working-tree` run (standards gate Step 1b), never beside it |
| Payment code touched | `code-reviewer` + lens `payment-review` |

If a named agent is not installed in this project, that axis is **not reviewed** — do not grade it yourself; the builder judging its own change is not a review. Report `UNREVIEWED(<axis>) — <agent> not installed (<pack> pack)` and end the run **INCOMPLETE**, naming the install that closes it (`/setup-project --include=<pack>`). Never silently skip the axis, and never claim a reviewer that did not run.

Block on any BLOCKER.

## Phase 7 — Improve (feed the learning loop)

- Run `/learn-from-task` to capture: symptom, root cause, fix shape, similar-bug count, telemetry gap.
- If similar-bug scan found N>1 occurrences: queue to `ai/dynamic/learned-patterns.md` as a project-wide concern → consider lint rule / codemod.
- If observability gap was filled: append to `ai/dynamic/feedback-learned.md` ("future code in this area should ship with X metric").
- If the bug class is preventable by a `.claude/rules/` update: queue to `ai/dynamic/decisions-pending.md`.
- If the test-engineer output was off-style: append correction to `ai/dynamic/feedback-learned.md`.

## Output

```
✅ Bug fix: <short title>

Phase 1 (Understand): symptom <X>, severity <Y>, repro confirmed locally.
Phase 2 (Organize): 10-step fix plan with TDD (failing test first).
Phase 3 (Retrieved): logs (correlation:<id>), trace, 3 patterns, 7 universals.
Phase 4 (Generated): regression test (failing), minimal fix, similar-bug scan (<N> hits).
Phase 5 (Updated): ai/status.md Recent Changes, postmortem at ai/audits/<file> (if warranted).
Phase 6 (Validated): test now passes, the tests the change reaches green, observability gap filled.
Phase 7 (Improved): /learn-from-task queued.

Severity:    <prod-down | degraded | minor>
Symptom:     <one line>
Root cause:  <one line>
Fix:         <one line + file:line>

Regression test: <path> — was failing, now passes
Similar bugs:    <N fixed | 0 found | filed TICKET-NNN>

Review verdict: APPROVE / REQUEST_CHANGES / BLOCK
Agents run:     <list>
Patterns consulted: <list>

Observability gap: <detected + fixed | none>

Docs updated:
  - ai/status.md Recent Changes
  - <any other>

Incident write-up: <ai/audits/... | not warranted>

Status: COMPLETE | INCOMPLETE | NEEDS_INPUT (brief waiting on the person) | NOT A BUG — <the rule>
        COMPLETE only when the regression test was OBSERVED failing before the fix and passing
        after, and the similar-bug sweep is recorded. Otherwise INCOMPLETE, naming what is
        still unproven + the exact next action.

Next:
  - /review-changes  (final independent pass)
  - Commit + open PR
```

## Hard rules

- Failing test BEFORE fix. Always.
- Root cause named before fix attempted.
- Similar-bugs scan done first — blast radius known. `N_found == N_fixed + N_explained + N_followup` enforced at merge.
- Observability gap checked — "why didn't we know sooner?".
- No incidental refactor in bug-fix PR. One feature per fix run.
- No new dependency in a bug-fix PR without a dependency review — a growing dep tree is a smell on a fix. See Phase 4 § Minimal fix.
- No skipping review.
- The standards gate runs at every tier; a bug that violated a baseline row is fixed with that row's mechanism.
- Prod-affecting bugs get a write-up.
- Trivial-tier is the default. Heavy ceremony (ADR + investigation doc + postmortem) is opt-in for library-level / race / security / data-loss bugs. Review is not ceremony: `code-reviewer` and `test-reviewer` run at every tier, the standards gate's Step 1b reviews whenever the diff triggers them, and under `/task` the panel of `card-run-record.md` § 5, at every tier.

## Related

### Sibling commands — where the boundary falls
- `/analyze-module` — finds defects across a module without fixing any. This command fixes one defect and its siblings. Running this on an unaudited module fixes the reported site and leaves the class.
- `/log-tail` · `/trace-flow` — the two evidence sources Phase 3 draws on: runtime signal and the static call chain. Neither concludes a root cause; this command does.
- `/endpoint-test` — the confirmation step when the fix touched a route. A green unit test and a green wire test are different claims.
- `/add-endpoint` — the behaviour was never built. A missing capability reported as a bug is misrouted here and produces a "fix" that is really a feature.

### Patterns
**The pattern-consultation table in Phase 3 is the list.** It maps bug *area* to the patterns that area's oracle lives in, and it is the one this command actually follows. A flat five-item list beside it would contradict it: `api-versioning` is not read on a null-check fix, and `ssr-safety` is not in the flat list but is in the table.

The only entries that apply on every run regardless of area:
- `ai/patterns/error-handling.md` — because a fix that changes what a failure looks like on the wire is a contract change.

### Rules
- `.claude/rules/backend-principles.md`
- `.claude/rules/concurrency-discipline.md`
