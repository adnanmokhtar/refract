---
description: Universal bug-fix workflow. Stack-aware (detects backend / frontend / mobile / fullstack from CLAUDE.md). Reproduce → diagnose → failing test FIRST → fix → verify → root-cause notes (TDD). The default fix-bug command for any project.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /fix-bug

> **This is the universal-minimum baseline.** It is the subset every project inherits. Pack equivalents (e.g. `templates/packs/backend/commands/fix-bug.md`) are **enriched supersets** that add ceremony (telemetry-gap check, signal-aware reviewer cascade, postmortems) on top of — never instead of — this baseline. Both share the two non-negotiable invariants in [`templates/snippets/fix-bug-core.md`](../../../snippets/fix-bug-core.md): **failing-test-first** and the **similar-bugs ledger**. If this file ever contradicts that snippet, the snippet wins.
>
> **`--plan`**: this command honours the universal handoff flag — see [`templates/snippets/plan-flag.md`](../../../snippets/plan-flag.md). `/fix-bug <desc> --plan` studies, gets the brief approved, reproduces and diagnoses (read-only, `diagnosis.md`), and writes the plan file, then exits before any edit. The plan embeds the brief and study, and its Outputs include the record. Its last Step runs `/fix-bug --resume=<run-id>` for Phase 5–6: the record, the rules check and the verifier.
>
> **`--resume=<run-id>`** (from `/task` after a parked card was answered, or from a plan's last Step): continue that run in its worktree, at the first step whose marker is missing:
> - `ai/runs/<run-id>/diagnosis.md` (4b);
> - a red run of the new test in `.claude/evidence/test-runs.jsonl`, then a locked `ai/runs/<run-id>/acceptance.json` (4c);
> - a green run of the same test after it (the fix);
> - `ai/runs/<run-id>/verdict.json` (the verifier);
> - the record folder (Phase 5).
>
> Do not study or ask again. Under `/task`, first copy `brief.md` from `record=` into the run folder again and move any pick in it into `decision.md`, so 4d finds the card picked. When the run folder is not there (another machine), start over at Phase 1's first bullet, "Open the run here", with the approved brief. The worktree `/task` cut holds no WIP code (it lives only on `wip/<branch>`), so the new test fails before any fix.
>
> **`--fast`** (emergency hotfix): production is broken and the fix must ship now. Branches from the **production/default** branch, makes the smallest correct change, writes **one** critical-path regression test (not the full class), opens a `[HOTFIX]` PR, and files a follow-up for full coverage + backport. See "§ `--fast` — emergency hotfix mode" below. `--fast` and `--plan` are mutually exclusive (planning is not an emergency posture).

## The Premise (read this first, internalize, do not deviate)

**The bug is real. The fix is small. The pattern almost always exists elsewhere.**

A reported bug is a sample, not the population. The same root cause that broke site A almost always broke siblings B, C, D — different files, different routes, same expression, same omission. Shipping a fix for site A only is the failure mode that produces "we already fixed this" reports next month.

**The agent's job is exactly this:**
1. Find the **root cause**, not the symptom — the smallest expression / line / branch that produces the bad behavior.
2. Write a **failing test FIRST** that reproduces the root cause, then apply the **minimum fix** at that site — change only what makes the failing test pass.
3. **Grep the codebase** for the same root-cause pattern (the literal expression, not a vague concept).
4. Fix **all N occurrences** in the same diff — or explicitly account for each hit (intentional / follow-up).

**The agent does NOT:**
- Ship a fix that ignores siblings of the same pattern. **One bug, one diff, all sites.**
- Refactor adjacent code that wasn't part of the bug — even if it "looks bad." Drift goes to `ai/dynamic/drift-log.md`, not into this PR.
- Draft an ADR for a trivial fix. ADRs document new defensive patterns; a 1-line null check is not a new pattern.
- Ask the user "are these really the same bug?" — apply the literal-expression test: same buggy expression = same bug, for the kinds it was proved for (`fix-bug-core.md` § 2).

**Asked once, before any code, as the project's `askPolicy` says** ([`ask-policy.md`](../templates/snippets/ask-policy.md) § 4):
- **The brief and its questions** (Phase 1, `study-before-build.md`): is it a bug or a recorded rule, every other place with the same behaviour, existing records, conflicts. The brief is approved before the fix, and nothing in it is assumed.

**On top of the brief, only these reach the person** (asked, or parked with their piece under `midRun: park`):
- The fix needs another repo (cross-repo blocker).
- Root cause sits in a shared utility / library and some caller relies on the old behaviour as a business rule. A ripple that is only technical is fixed at the root, every caller's tests run, and the callers are listed in the summary (and, under `report: end`, in the run's decisions).
- The bug reveals a missing test class that needs a new tool or dependency — a decision card (`.claude/templates/snippets/decide-before-change.md` § 8), picked as `askPolicy` `technical` says. A missing class the project's own tooling can run is added in this change and named in the summary.

That's it: the brief, plus three escalation triggers. Once the brief is approved, everything else — sibling-scan, fix-all-N, verify with the project's existing tests — is one diff with no further questions. Default is **trivial-tier**: a short brief, then the fix.

## Closure-verb table (bug complexity → ceremony)

| Tier | Trigger | Required artifacts | Skipped |
|---|---|---|---|
| **Trivial** (default) | 1 site, 1-line fix, root cause obvious from the report | Failing test → fix → test passes | Plan, ADR, investigation doc, the similar-bugs ledger (one site — which the places walk below, run at every tier, confirms) |
| **Standard** | ≥2 sites of the same pattern OR fix touches ≥3 lines OR root cause requires reading 2+ files to understand | Code edit + similar-bugs scan with `N_found == N_fixed + N_explained + N_followup` accounting + 1-paragraph "what was wrong" note in PR description | ADR (unless introducing a new defensive pattern), separate investigation doc |
| **Heavy** | Library-level pattern, race condition, security/privacy/data-loss implication, schema migration | Code edit + ADR (new defensive pattern) + investigation doc + the extra lenses its signal fires (security, business) | — |

Trivial is default. Heavy investigation-then-plan-then-fix-then-ADR ceremony is opt-in for genuinely heavy bugs only. Most fixes are 1-line.

**Review is not ceremony.** `code-reviewer` and `test-reviewer` run at every tier, Trivial included (4e). Under `/task` the one review rule holds — [`card-run-record.md`](../templates/snippets/card-run-record.md) § 5: one round of the panel with the reviewer of every area the diff touches, then one reader of the fixes; a small card is read by `code-reviewer` beside its risky areas' reviewers — and this table never removes a reviewer. Trivial skips only the design read.

## Standards gate (all tiers)

Run [`templates/snippets/standards-gate.md`](../../../snippets/standards-gate.md) with the baseline for the detected stack (`backend-api`, `web` or `mobile`), plus `data` when the fix touches an entity, migration, query or repository. A fix fires the rows for what it touches, and `QG-2` always. Two things are specific to bugs:

- **When the bug is a baseline violation, the fix is the baseline mechanism.** A duplicate email is fixed by the unique constraint (`DATA-1`) plus the conflict mapping (`DATA-2`), not by a check-then-insert; a hung request by a timeout (`RES-3`), not a longer one.
- **The similar-bugs scan searches for the violated row, not only the expression.** Every other natural key without a unique constraint, every other client without a timeout — fixed, explained or ticketed, under the same `N_found` accounting.

## Similar-bugs scan (mechanical halt — applies at standard + heavy)

It runs twice. First in the study (Phase 1), for the pattern the report already shows, so the brief
lists those sites. Then here, after the reported-site fix, for the root-cause pattern diagnosis
found. A site with the same literal expression is the same bug: fixed and listed, with no new
question. A broader or different fix is a question (`study-before-build.md` § 3).

1. **Grep the codebase** for the literal root-cause pattern (the actual buggy expression — `if (user)` not `null check`; `.map(x => x.toLowerCase())` not `case insensitivity`).

1b. **Walk the places of the thing, at every tier.** Every list, filter, report, print, export, log and portal that shows or counts what the bug is about ([`study-before-build.md`](../templates/snippets/study-before-build.md) § 2b lists them) is checked for the same wrong behaviour. A place that does the same wrong thing is a hit, whatever its code looks like: the reported screen is one example of the class, not its scope. A sibling whose behaviour depends on outside data is measured against that data, not judged by reading its code (`fix-bug-core.md` § 2).

2. **Count hits.** Each hit is one of three:
   - **Fixed** — same fix applied in this PR.
   - **Explained** — 1-line note in PR: "this hit is intentionally different because X" (e.g., this site has a non-null guarantee from upstream).
   - **Follow-up** — separate ticket created, ID referenced in PR. Used when fixing all hits would make this PR too large.
3. **Mechanical halt:** PR refuses merge if `N_found != N_fixed + N_explained + N_followup`. Every hit is accounted for; no silent skips.

**Trivial-tier exception:** a trivial fix has one site, and the places walk (1b) is what says so: it runs at every tier, and the grep alone never makes a fix trivial. The moment a 2nd hit appears, the row auto-promotes to standard-tier and the scan becomes mandatory.

## Phases applied

Trivial-tier collapses Phases 5 (Update) and 7 (Improve) into one-line entries. Heavy-tier ceremony (all 7 phases) is opt-in.

All 7 (Understand → Organize → Retrieve → Generate → Update → Validate → Improve), with **Phase 4 = TDD (failing test FIRST, then fix)** — described below for the heavy-tier case.

## § `--fast` — emergency hotfix mode

Use when production is actively broken and time-to-mitigation dominates. `--fast` does not *drop* the discipline — it *reorders* it so the smallest correct fix ships now and the full ceremony follows as a tracked follow-up. It never skips the two non-negotiable invariants in [`fix-bug-core.md`](../../../snippets/fix-bug-core.md); it narrows their scope for this one PR.

**What changes vs a normal run:**

| Step | Normal | `--fast` |
|---|---|---|
| Branch | `fix/<slug>` from current | **`hotfix/<slug>` cut from the production/default branch** (so the fix lands on what's live, not on unshipped work) |
| Test | Failing test first, generalized to the bug class | **One failing critical-path test first** that pins *this* production symptom — still red-before-fix, but not the whole class |
| Fix size | Minimal | **Minimal + bounded**: target ≤50 changed lines; a bigger fix means this isn't a hotfix — fall back to a normal run |
| Similar-bugs scan | Inline, all N in this PR | **Deferred to the follow-up** — note the pattern; do not expand the hotfix PR to chase siblings |
| Reviewers | Full cascade | **Fast cascade**: `@code-reviewer` + (`@security-auditor` iff the bug touches auth/tenant/data) — blocking; others deferred |
| PR | Standard | **`[HOTFIX]` title + label**, body states blast radius + the mitigation, links the follow-up |
| Follow-up | — | **Mandatory ticket**: full similar-bugs scan, generalized regression test, failure-catalog entry, and **backport** of the fix into the mainline branch if it diverged |

**Still mandatory even in `--fast`:**
- **The brief, in one line, before the fix.** Production is down, so the wait is skipped unless the brief has an open question; a question still stops the fix.
- **Failing test before the fix.** The critical-path test must be red for the diagnosed reason, then green after. An unverified hotfix is how the second outage starts.
- **Root cause, not symptom.** A `try/catch` that swallows the error is not a hotfix — it's a new bug with a deadline.
- **The follow-up is filed before the PR merges.** "We'll do it later" without a ticket ID = it never happens; the mechanical halt is: `--fast` PR refuses merge unless it references a follow-up ticket.

**Hard halt:** if the smallest correct fix exceeds ~50 lines, touches a shared library with wide ripple, or requires a schema migration, `--fast` is the wrong tool — stop and tell the user this needs a standard (or heavy-tier) fix, not a hotfix.

## When to use / NOT to use

- USE: any bug — server error, wrong UI, broken flow, intermittent failure, perf regression.
- USE: regression — a previously-working feature stopped working.
- USE: customer-reported issue with reproducible signal.
- NOT: a feature request → use `/add-feature`.
- NOT: a refactor without a bug → use `/refactor` (code-quality).
- NOT: a perf optimization without a regression → use `/profile-perf` (performance).

## Phase 1 — Understand (the bug)

### Intent gate (mandatory pre-step)

Parse the user's description for keywords that indicate a different command is the right choice. `/fix-bug` is for INCORRECT BEHAVIOR — wrong output, crash, error, regression. NOT for visual polish, enhancement, or new features.

**Universal keyword routing** (add / enhance / audit / …): see [`templates/snippets/intent-gate-skeleton.md`](../templates/snippets/intent-gate-skeleton.md).

| User description contains | Right command | Action |
|---|---|---|
| "broken" / "crash" / "error" / "wrong output" / "regression" / "doesn't work" — actual bug | `/fix-bug` (this command) | Proceed |

If ambiguous: "is this incorrect behavior, or a quality / enhancement task?" is the first question in the brief (Phase 1, below), asked with the others before any code. Route on the answer.

If user insists on `/fix-bug` for a non-bug task, proceed but flag in the run summary that a redirect was suggested but overridden.

### Standard inputs

Capture from user / ticket:
- **Symptom**: what does the user see / experience?
- **Expected**: what should happen instead?
- **Reproducer**: smallest set of steps that triggers it. If not reproducible, that's a finding.
- **Frequency**: every time / sometimes / rare.
- **Environment**: production / staging / dev. Which version. Which device / browser. Which user / tenant.
- **First seen**: when did it start? (Helps bisect.)
- **Severity**: outage / data corruption / functional failure / cosmetic.

If user provides a stack trace, error message, log line, or screenshot, treat as primary evidence.

### Is it a bug? Then the brief (before any code)
- **Open the run here.** Run id `<YYYYMMDD>-<slug>-<4hex>`; create `ai/runs/<run-id>/`. Under
  `/task` (`brief=approved`, `record=<folder>`), copy `brief.md` and `study.md` from the record
  folder into the run and go to Phase 2. The card was studied and approved, and `/task` has
  already settled whether it is a bug. Under `/task`, keep the card's run record in `record=` as
  you go ([`card-run-record.md`](../templates/snippets/card-run-record.md)): `run.json` with the tier
  from the closure-verb table (`trivial`, `standard`, `heavy`) and its reason, the `dispatch` from
  `brief.md`'s last `dispatched:` line, each stage as it ends — `red` with its `cmd` once 4c's
  red run is recorded, before any line of the fix, and the verifier's PASS in
  `ai/runs/<run_id>/verdict.json` before the last `review` (card-run-record.md § 8) — every reviewer with its
  stamped review: the reviewer's own output as `persist-review.sh` stamps it under `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (the reviewer is dispatched with the Agent tool, briefed with the run's `run_id`, and ends with its `refract/findings/v1` object), read there by the closure check, every finding of it a line of
  `review.md`; the `run_id` and each stage's `head` in `run.json`. On a resume (`--resume=<run-id>` or `resume=1`) the command appends to the record — new stages, new findings, a new `review` stage after a fix — and never reopens or rewrites what is there. Its other files: `design.md` (4d) and `review.md` (4e).
- **Study the area** with [`study-before-build.md`](../templates/snippets/study-before-build.md)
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

## Phase 2 — Organize (decompose)

Detect the bug class:

| Class | Signal | Stack |
|---|---|---|
| 5xx error | server returns 5xx | backend |
| 4xx error (client error reported as bug) | server returns 4xx but should accept | backend (validation) |
| Wrong response shape | server returns wrong structure | backend |
| Wrong response data | server returns wrong values | backend / data |
| UI doesn't render | frontend / mobile blank | frontend / mobile |
| UI renders wrong | frontend / mobile shows wrong | frontend / mobile |
| Form / input not working | frontend submit broken | frontend |
| Crash | mobile crash | mobile |
| Slow / timeout | performance | performance pack |
| Race condition / intermittent | timing-dependent | varies |
| Cross-tenant data leak | security | security pack — escalate |
| Auth / permission wrong | access control | security pack — escalate |

Stack detection from `CLAUDE.md` declares stack. The command dispatches to relevant agents (see Phase 4).

## Phase 3 — Retrieve

**MUST read** [`templates/governance/core-discipline.md`](../templates/governance/core-discipline.md) before generating code fixes.

Read in order:
1. The reproducer steps + any attached evidence (logs, screenshots, traces).
2. `CLAUDE.md` — declared stack + anti-patterns.
3. `ai/architecture.md` — module boundaries.
4. `ai/failures/` *(if the project maintains a failure catalog)* — has this class shipped before? Cite the failure entry if so; skip silently if the directory doesn't exist.
5. The file(s) the symptom points to (controller / view / endpoint).
6. Recent commits to those files (`git log --oneline -10 <file>`) — bisect candidate.
7. Relevant patterns from `ai/patterns/`.
8. Related rules in `.claude/rules/`.

For backend: APM trace if available; database query log; recent migrations.

For frontend: browser console, network tab, recent UI commits.

For mobile: crash logs (Crashlytics / Bugsnag), recent native bridge changes.

## Phase 4 — Generate (the fix)

### 4a. Reproduce

Get the bug to fire deterministically. If you can't reproduce, you can't fix:
- Try the user's exact reproducer.
- Try with same env (staging / dev / prod-like).
- Try with same data shape (production-shaped, not synthetic).
- Try at the same scale (concurrency, N items in list, etc.).

If still not reproducible:
- Hypothesize: race condition / data shape / specific user / specific tenant.
- Add observability (log, metric, trace) to next occurrence.
- Document inability to reproduce as a finding; ship the observability.

### 4b. Diagnose

Write the diagnosis (root cause, the site, the evidence) to `ai/runs/<run-id>/diagnosis.md`, so a parked or planned run can resume from it.

Trace the bug to its root cause:
- For backend: trace through controller → service → repo → DB. Where does the wrong value originate?
- For frontend: trace state → render path. Which prop / store value is wrong?
- For mobile: trace navigation / state / native bridge.

The bug-investigator agent does this systematically. Dispatch:

```
@bug-investigator reproduce + diagnose: <symptom>; reproducer: <steps>
```

Output: root-cause file path + line + explanation.

### 4c. Failing test FIRST (TDD — mandatory, before any fix)

Write the regression test **before** touching the fix. Dispatch the project's test specialist (or write inline if none) with the diagnosed root cause + a spec for a test that REPRODUCES the bug:

```
@bug-investigator named the root cause; now write a test that fails BECAUSE of it.
```

Requirements:
- The test currently **FAILS** — and fails for the diagnosed reason, proving it catches *this* bug (not some unrelated assertion).
- **Deterministic** — no `sleep`, seeded randomness, real clock; fake time / fixed seeds only.
- **Right level** — unit for pure logic; integration for DB; e2e for HTTP; widget/render test for UI.

**Do not proceed to the fix until the test reliably fails.** A fix written before a failing test is a hypothesis, not a verified repair — this ordering is the whole point of the command.

**The red run is evidence, not a sentence.** Run the new test through `.claude/hooks/test-lane.sh record '<the test command>'` — it runs the test (through the lane only if it is a full suite) and appends the run, exit code and output tail to `.claude/evidence/test-runs.jsonl`. That record — non-zero exit, output failing for the diagnosed reason — is the red run; "I saw it fail" is not. Then write the contract the fix is judged against ([`acceptance-contract.md`](../templates/snippets/acceptance-contract.md)): `ai/runs/<run-id>/acceptance.json` with one `kind: "regression"` criterion — `WHEN <the reproducer> THE <system> SHALL <the expected behaviour>`, the test you just wrote, its command — plus a criterion per further site the similar-bugs scan fixes. Lock it: `.claude/scripts/lock-acceptance.sh <run-id>`. The fix may not touch the test that proves it.

### 4d. Fix (minimal)

**Under `/task`, above Trivial, the fix is read before it is written.** The diagnosis, every site of the similar-bugs ledger, the fix's shape and where its guard lives go into `record=`'s `design.md`, and `@plan-critic` (delivery pack) reads it before the first production line, its output stamped by `persist-review.sh` ([`card-run-record.md`](../templates/snippets/card-run-record.md) § 6).

The fix should be:
- **Minimal** — change only what makes the failing test pass.
- **Targeted** — at the root cause, not a workaround.
- **Reversible** — safe to revert if the fix has unintended consequences.
- **Anchored** to existing conventions (don't introduce new patterns to fix one bug).

If the fix needs something the project does not run today (a dependency, a store, a queue, a cache, a scheduled job) or a new pattern, write a decision card first (`.claude/templates/snippets/decide-before-change.md`): the ways to fix it, the existing primitive first, with no "leave it" option, since a bug is fixed. The person picks under `askPolicy` `technical: ask`; under `technical: decide` its `Recommend:` option is built and listed in the end report. The card and the pick go to `ai/runs/<run-id>/decision.md`, and the pick gets an ADR before merging.

### 4e. Verify

Three layers of verification:
1. **The failing test from 4c now passes** — run it again through `test-lane.sh record '<cmd>'`, so the green run is recorded beside the red one. (Same test, flipped red → green by the fix.)
2. **The regression test generalizes** beyond the exact reproducer to the whole bug class — broaden it if it only pins the single reported input.
3. **No new regressions in surrounding tests.** Run the full test suite; no new lint / type errors.

For UI bugs: visual verification (screenshot or video).
For mobile bugs: verify on iOS + Android.
For backend bugs: verify with production-shaped data.

**The judge is not the investigator.** `@bug-investigator` produced the diagnosis, so it never grades it. Dispatch `@verifier` in `acceptance` mode with a [delegation brief](../templates/snippets/delegation-brief.md) — `run_id`, `mode: acceptance`, the contract path, the touched paths, the bug report; never the investigator's write-up or yours. It checks that the regression test expresses the reported behaviour (not a proxy), that a RED record of it exists in `.claude/evidence/test-runs.jsonl` from before the fix (it copies that record into the verdict; `persist-verdict.sh` refuses a PASS whose red run is not in the log), that it is green at HEAD, and that the fix lands on the diagnosed root cause. Read `ai/runs/<run-id>/verdict.json`: the fix is verified only when it says `PASS`, fresh, signed `verifier`. Not installed → `UNREVIEWED(diagnosis)`, INCOMPLETE.

Then the review lenses (their candidates go through refute-before-report before anything is posted — [`posting-bar.md`](../templates/snippets/posting-bar.md)):
- `@code-reviewer` — fix quality + convention adherence.
- `@test-reviewer` — does the regression test genuinely catch the bug class, not just the one input?
- Under `/task`: one round at every tier, with the reviewer of every area the diff touches, then one reader of the fixes ([`card-run-record.md`](../templates/snippets/card-run-record.md) § 5), each one's the reviewer's own output as `persist-review.sh` stamps it under `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (the reviewer is dispatched with the Agent tool, briefed with the run's `run_id`, and ends with its `refract/findings/v1` object), read there by the closure check, and every finding of every reviewer into `record=`'s `review.md` with its outcome (`fixed <sha>`, `decided — <reason>`, `asked — <where>`).
- `@security-auditor` if the bug class touches auth / tenant / data integrity.
- Business pack, when installed: `@workflow-integrity` if the bug is in a status transition, `@domain-model-auditor` if it moves money, stock or a balance, `@business-auditor` if it is in a forward action or its inverse (cancel, refund, resend). Each reads `ai/business-rules.md` and `ai/business-flows.md` first; a bug there is usually one case of a class the same flow has elsewhere.

## Phase 5 — Update

> **Under `/task` this phase runs before 4e's reviewers, not after them.** The knowledge files below
> (the failures index, the changelog, a changed rule, a pattern, a decision) are written and
> committed with the fix, so the reviewers judge them with it; a commit after the last `review` stage
> is refused by the closure check ([`card-run-record.md`](../templates/snippets/card-run-record.md) § 5). The record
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

- `ai/failures/_index.md` — one appended `### <YYYY-MM-DD> — <slug>` entry (the ONE append-only failure catalog; never a per-entry file). Captures: what we tried, why it failed (if previous attempts), root cause, what we did, don't-retry conditions.
- `ai/dynamic/changelog.md` — entry for the bug fix.
- `ai/patterns/<name>.md` — IF a new pattern was extracted to prevent recurrence (rare; usually the existing convention covered it).
- `ai/decisions/<NNNN>-*.md` — IF the fix required an architectural choice.

## Phase 6 — Validate

- The reproducer is now green.
- Regression test added.
- Full test suite passes.
- No new lint / type errors.
- Cross-stack: if the fix touched multiple layers, both verified.
- Standards gate closed — every fired row MET or n-a, else INCOMPLETE.

## Phase 7 — Improve

- If similar bug shipped before AND no regression test prevented it → root-cause the gap (test framework deficiency? coverage gap? pattern not enforced?).
- If the bug class is recurring → propose a rule / pattern preventing it.
- If diagnosis was hard (took > 2 hours) → propose better observability (log / metric / trace) so next time is faster.

## Output format

```
## /fix-bug — <one-line description>     Status: FIXED | NEEDS_INPUT (brief waiting) | NOT A BUG — <the rule>

Brief:          approved by <person | the /task card> · questions <n asked, all answered>
Symptom:        <description>
Stack:          <detected from CLAUDE.md>
Reproducer:     <steps>
Severity:       <outage / data / functional / cosmetic>

Root cause:
- File: <path>:<line>
- Cause: <one-line description>
- First introduced: <commit-sha> by <author> on <date> (if bisected)

Fix:
- Files modified: <list>
- Approach: <one-line description>
- Tests added: <list>

Verification:
- Red run:      <ts> `<cmd>` exit <n>   (.claude/evidence/test-runs.jsonl — before the fix)
- Verifier:     ai/runs/<run-id>/verdict.json — PASS | FAIL | CONCERNS
- Reproducer: PASSING (was failing)
- Regression test: added
- Full test suite: PASSING
- Manual: <verified on iOS + Android / browser X / staging>

Knowledge updates:
- ai/failures/<file> — root cause documented
- ai/dynamic/changelog.md — entry added
- ai/features/<date>-<slug>/ — brief, study, design (cause + fix), acceptance
- ai/business-rules.md + history — when the fix changed a rule
- ADR <NNNN> (if applicable)

Open follow-ups:
- <thing flagged>
```

## Hard rules

- **Reproduce first, failing test second, fix third.** A fix without a reproducer is a hypothesis; a fix without a *failing* test is unverified.
- **Failing test BEFORE fix. Always.** The test must fail for the diagnosed reason before a single line of the fix is written (matches the backend pack sibling and the canonical Phase-4-=-TDD rule) — and the red run is a `test-lane.sh record` entry, not a claim.
- **The verifier grades the diagnosis, never the investigator.** The fix is verified only by a fresh `verdict.json` PASS.
- **Root cause, not symptom.** Don't paper over with try/catch + log.
- **Failure-catalog entry.** Future you (or your colleague) shouldn't repeat the diagnosis.
- **Cross-stack verification when applicable.** A backend fix that needs a frontend change isn't done.
- **Surgical scope.** Don't bundle "while I'm here, let me clean up X" into a bug fix PR.

## Failure modes

- "Fix" was actually a workaround — bug returns when conditions slightly change.
- Fix introduced a NEW bug in adjacent code.
- Fix worked in dev / not in production due to environment difference (config, scale, data).
- Regression test only covers the exact reproducer; doesn't generalize to the bug class.
- Diagnosed wrong root cause; fix masks the symptom but real issue lurks.
- Fix in one layer; bug surfaces again because root is in adjacent layer (e.g., backend-fixed but frontend retry triggers it again).
- Failure-catalog entry too vague ("auth bug" instead of "JWT signature verification failed when issuer rotated keys mid-session").

## Related

- `@bug-investigator` agent — the diagnosis specialist (auto-dispatched by Phase 4b); it diagnoses, it does not grade.
- `@verifier` agent — the independent judge of the fix (Phase 4e), from the baseline.
- `@code-reviewer` — fix-quality reviewer (auto-dispatched by Phase 4d).
- Stack-specific `/fix-bug` commands in pack equivalents (backend has its own enriched version; this is the universal baseline).
- `/profile-perf` — when the "bug" is actually slowness.
- `ai/patterns/api-contract.md`, `error-handling.md`, etc. — patterns the fix should respect.
- `ai/failures/_index.md` — read first **if present**; the bug class may already be cataloged. Absent on projects without a failure catalog — skip silently, don't fabricate the path.
