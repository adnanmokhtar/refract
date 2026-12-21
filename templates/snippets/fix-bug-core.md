---
purpose: The two non-negotiable invariants every /fix-bug variant shares — failing-test-first (TDD) and the similar-bugs blast-radius ledger. Baseline and pack fix-bug commands link here so they cannot silently diverge on the load-bearing mechanics.
imported-by: templates/repo-baseline/.claude/commands/fix-bug.md (universal minimum) + templates/packs/backend/commands/fix-bug.md (enriched superset).
---

# /fix-bug core invariants (shared, non-negotiable)

Every `/fix-bug` variant — the universal baseline and every pack superset — MUST honour both invariants below. Packs ADD ceremony (telemetry gap check, reviewer cascade, postmortems); they never relax these two.

## 1. Failing test FIRST (TDD ordering)

Phase 4 order is **Reproduce → Diagnose → write FAILING test → minimal fix → verify** — never fix-then-test.

- The test is written **before** the fix and currently **FAILS for the diagnosed reason** (proving it catches *this* bug).
- Deterministic — no `sleep`, real clock, or unseeded randomness.
- Right level — unit / integration / e2e / widget per where the root cause lives.
- **Do not write the fix until the test reliably fails.** A fix before a failing test is an unverified hypothesis. This is the whole point of the command.
- **The red run is a record, not a claim.** Run the test through `.claude/hooks/test-lane.sh record '<cmd>'` before the fix and again after it; the runs land in `.claude/evidence/test-runs.jsonl`, written by the script. The fix is judged against a locked `kind: "regression"` contract ([`acceptance-contract.md`](acceptance-contract.md)), and by the `verifier` — never by the agent that diagnosed or fixed it. A verdict that cites no red record before the fix is refused by `persist-verdict.sh`. This one test runs at every test level, `no-test` included; the level ([`test-level.md`](test-level.md)) decides only the suites around it.

## 2. Similar-bugs blast-radius ledger

A reported bug is a sample, not the population. After fixing the reported site, run two searches, count hits, and account for every one:

- **The literal root-cause pattern** (not a vague concept), grepped across the codebase.
- **The places of the thing.** Every list, filter, report, print, export, log and portal that shows or counts the thing the bug is about ([`study-before-build.md`](study-before-build.md) § 2b lists them) is checked for the same wrong behaviour. A place that does the same wrong thing is a hit, whatever its code looks like: the reported screen is one example of the class, not its scope.
- **A sibling is measured when the cause lives in data.** When the root cause depends on what an outside system or a tenant's data holds (a carrier's zone list, a store's catalogue, a workspace's settings), "the siblings keep today's behaviour" is not a verdict. Each sibling gets a row: measured (the call made, or the rows read, and what came back) or not measurable (why), and a not-measurable sibling is reported, never counted as fine.

`N_found == N_fixed + N_explained + N_followup`

- **fixed** — same fix applied in this diff (preferred default).
- **explained** — 1-line rationale why this hit is intentionally different. A hit that serves another kind of customer or record is not the same bug by its looks: [`refute-before-report.md`](refute-before-report.md) § 0 decides, and no rule found is a question.
- **followup** — tracked ticket id; out of scope for this diff.

Merge HALTS on `N_found != N_fixed + N_explained + N_followup`. Both searches run at every tier, Trivial included: a fix is one site because the places walk found one, never because its diff is one line. Trivial tier confirms `N_found == 1`; the moment a 2nd hit appears the row promotes to standard and the ledger becomes mandatory.

---

A variant that violates either invariant is broken, regardless of how much other ceremony it carries.
