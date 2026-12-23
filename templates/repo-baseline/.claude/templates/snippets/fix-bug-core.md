---
purpose: The two rules no /fix-bug run may skip, at any size — the failing test first, on record, and the count of every place with the same fault. Both fix-bug commands and the reviewers that check a fix link here.
imported-by: templates/repo-baseline/.claude/commands/fix-bug.md (every project) + templates/packs/backend/commands/fix-bug.md (a backend project's copy) + every pack's `*-fix` command.
---

# /fix-bug: the two rules no run skips

## 1. The failing test comes first, on record

- **Before the fix, the test runs red for the diagnosed reason**, through `.claude/hooks/test-lane.sh record '<cmd>'`, and
  once more after the fix. The script writes both runs to `.claude/evidence/test-runs.jsonl`; "I saw it fail" is not a
  record. A project without the hook pastes the failing output in the report.
- Deterministic — no `sleep`, real clock, or unseeded randomness. The level is where the cause lives: unit, integration, e2e or widget.
- This one test runs at every test level, `no-test` included ([`test-level.md`](test-level.md) decides only the suites
  around it).
- **Whoever fixed it never judges it.** `code-reviewer` reads the red run beside the report. On the full path the
  `verifier` grades a locked `kind: "regression"` contract ([`acceptance-contract.md`](acceptance-contract.md)), and
  `persist-verdict.sh` refuses a verdict that names no red run from before the fix.

## 2. Every place with the same fault is counted

A reported bug is a sample. Two searches, at every size:

- **The wrong expression itself**, as it is written (`if (user)`, not "null check"). When the bug broke a guarantee,
  search for the missing guarantee too: every other natural key without a unique constraint, every other client without a
  timeout.
- **Every place of the thing**: each list, filter, report, print, export, log and portal that shows or counts it
  ([`study-before-build.md`](study-before-build.md) § 2b). The reported screen is one example, not the scope.

**A sibling is measured when the cause lives in data** (a carrier's zone list, a store's catalogue, a workspace's
settings). It gets a row: measured (the call made or the rows read, and what came back), or not measurable (why). Not
measurable is reported, never counted as fine.

`N_found == N_fixed + N_explained + N_followup`, in the PR text. The merge halts until it holds.

- **fixed**: the same fix, in this change. The default.
- **explained**: one line saying why this one differs. A hit that serves another kind of customer or record is not the
  same bug by its looks: [`refute-before-report.md`](refute-before-report.md) § 0 decides, and no rule found is a question.
- **followup**: a ticket id. Only when fixing every hit would make the change too large to read.

A fix has one site because the search found one, never because its diff is one line. A second hit makes it at least medium.
