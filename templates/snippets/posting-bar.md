---
purpose: The posting bar every review applies before a finding reaches a human — three severities, a nit cap, no style where a formatter exists, Important-only after round 1, escalation on round 3. Shared by every review lens, every review command and the review records persist-review.sh writes.
---

# Posting bar — what a review is allowed to say

Applied after [`refute-before-report.md`](refute-before-report.md) and before anything is printed, recorded or posted to a PR. A candidate that did not survive verification is never posted.

## 1. Three severities, one vocabulary

| Severity | Means | Blocks? |
|---|---|---|
| **IMPORTANT** | A verified defect this change introduced, touched or copied: a wrong result, data loss, a crash, a contract break, a security hole, a *measured* performance or accessibility violation | Yes — the run is not COMPLETE while one stands |
| **NIT** | Real, small, worth one line: a misleading name, a missing edge-case test that is no criterion, a clearer shape the siblings use | Never |
| **PRE-EXISTING** | A real defect in code this change neither introduced, touched nor copied | **Never blocks a diff review**; listed with its probe (refute-before-report § 5) |

A command that ranks by a domain scale (security's CRITICAL…LOW, an audit's P0…P3) maps it when it posts: at or above its blocking threshold is IMPORTANT, the rest a NIT or not posted. The verdict is
**PASS · CONCERNS · FAIL**; security's GO · GO-UNVERIFIED · NO-GO are aliases of the same three.

## 2. Caps and exclusions

- **At most 5 NITs per review** (`THR-NIT-CAP`), the ones that matter most; the rest are dropped silently. `persist-review.sh` refuses a record with more.
- **No style where the project has a formatter or linter for it.** Refused at persist time.
- **Never a finding a linter, type checker, test run or scanner already reported.** Cite its output as evidence.
- **Every finding is one sentence:** *When <condition reachable in real use>, <code at file:line> produces <observable wrong outcome> instead of <expected outcome>.* One that cannot be written so is an
  opinion.

## 3. Rounds

| Round | What may be posted |
|---|---|
| 1 | IMPORTANT, up to 5 NITs, PRE-EXISTING |
| 2 | **IMPORTANT only** |
| 3+ | Still open: the requirement, the design or the contract is wrong. Escalate to a human with the finding and its history; no round four |

`persist-review.sh` numbers the rounds per lens per run, refuses NITs from round 2, and stamps `escalate: true` when round 3 still carries an IMPORTANT finding.

## 4. What reaches the human

One line per IMPORTANT finding with its proof, the NITs, the PRE-EXISTING list, and the tally of refute-before-report § 5. An empty review says so in one line: "no IMPORTANT finding; N candidates refuted".

The hosted-review twin of this file is `REVIEW.md` in the project root when the project uses one.
