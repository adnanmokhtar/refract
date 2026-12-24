---
description: "Close the findings of a /quality-audit report, or one by id: wrong behaviour is proved by a failing test first and fixed at the root, clean-up is pinned first and measured. Sweeps the same fault elsewhere, checks its own diff for weakened tests. Stops on contract, data or dependency changes."
kind: command
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /quality-fix [audit-report-path | finding-id ... | --all]

A finding is closed when its proof passes for every variant of its class and nothing that was right before broke. This command finds nothing new and fixes no guess.

## Start

- Input: `## What to do next` in the newest `ai/audits/<date>-quality.md` (several: confirm which), finding ids from it, a `/test-fix` hand-off, or one finding the user states with its place, class and evidence. **None: HALT**, run `/quality-audit`. Never build a list from a fresh scan.
- `git status --porcelain` must be empty, or the user's work committed on their word. Never stash. `FIX_BASE=$(git rev-parse HEAD)`.
- Order: BLOCKER, HIGH, MEDIUM, LOW; a shared helper before its callers.
- Read the page and stack file of the detector that raised each finding, the spec for the right behaviour, and one sibling that does it right. An expected value never comes from what the code returns today.
- Elsewhere: one bug outside an audit `/fix-bug`; a rename or extract `/refactor`; a project clean-up `/optimize`. Rows tagged `security-class`, `data-class` or `resilience-class` go to that pack's fix command when it is installed, else they are fixed here.

## Stop and ask first

List it, ask, and go on with the rest (when to ask: [`ask-policy.md`](../../../snippets/ask-policy.md)):

- A public contract changes: status code, body, exported signature, event or file format, fail-open to fail-closed, or a name with no caller here that others may use.
- Data changes: stored format, migration, backfill, rounding mode or point, business time zone, enum numbers.
- A dependency is added or removed.
- **An existing test pins the fault** (`SPEC_CONFLICT`): quote the spec and the test, say which the spec supports, touch neither. A test locked by an acceptance contract is never edited here.
- A repo-wide switch: strictness or a rule turned on everywhere, any CI change.

## Two lanes

**Behaviour changes on purpose: failing test first.** All of `error-handling-scan`; `type-safety-scan` §1 to §3; `correctness-smell-scan`; a suppression over a live bug (`suppression-scan` §2); a check that never ran (`dead-code-scan` §3); copies that disagree (`duplication-scan` §1, §2). Never pin today's behaviour first: that locks the fault in.

**Behaviour stays: pin first, then measure.** `type-safety-scan` §4; blanket or stale suppressions and rules off (`suppression-scan` §1, §3). Unused files, exports, flags and disabled code, clones a change added, every `architectural-diagnosis` row: hand to `/simplify` (a diff), `/refactor` (one target) or `/optimize` (several), with the finding and its proof.

## For each finding

1. **Verify again** ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: leave it, note why. Unconfirmed: run its settling test first.
2. **Prove before any edit.** Failing first: a test at the real entry point with the reported input fails **for the stated reason**; paste the line. It passes: the finding is refuted. No harness: record the input and the wrong output, mark `proof: probe`. Pin first: a test of today's behaviour (`test-shield`), which a one-line break turns red; note the number at the base.
3. **Fix the root** with the project's own piece (error mapper, validator, money type, clock, `finally`), in the shared helper when that is where it lives. One behaviour change, the one the finding names.
   **Never a fix:** a wider catch, a retry around the fault, a suppression, a cast, a special case for the reported input, a test loosened or deleted, a limit raised, an ignore or baseline entry.
4. **Every variant passes**, not only the reported one: the class's list in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Class variants (code quality), and for any number, size, date or text the function takes, V83: 0, 1, n-1, n, n+1, empty, largest, null, money ties, zones. The module's own tests stay green, unedited. Clean-up: the number fell and no other rose.
5. **Run the detector again** on that place. It must be quiet and show nothing new. No shell: put its question to the new code.
6. **Check your own diff:**
   ```bash
   python3 .claude/scripts/test-integrity.py --base="$FIX_BASE" --json   # weakened, skipped or deleted tests
   python3 .claude/scripts/oracle-check.py --base="$FIX_BASE" --json     # tests that assert nothing
   bash <suppression-scan folder>/scripts/fix-diff-check.sh "$FIX_BASE"  # assertions removed, suppressions added, tool config touched
   ```
   Exit 1 from either Python script: not closed. Exit 2: `blocked`, never clean. A changed assertion is `SPEC_CONFLICT` unless the user approved it. An added suppression or cast is reverted. Tool config may only get stricter. Scripts absent (also look in `~/.claude/templates/repo-baseline/.claude/scripts/`): read the diff for the same things and say so.
7. **Look for the same fault elsewhere.** Say the cause in one line, search it, and put each hit through step 1. `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md)).

Then the project's tests once ([`test-level.md`](../../../snippets/test-level.md)); with unhandled rejections fatal if an error row closed; under two far zones if a time row closed; `smoke-verify`, type check and lint. Red reopens the finding that caused it.

**Commit** one finding at a time, only where the repository allows it: `fix(<scope>): <what is right now>` or `refactor(<scope>): …`, the pin in its own commit before. Otherwise leave it staged and say so.

## Report

Update the audit file (or a `-fix.md` beside it) with this table:

```
| Finding | Lane | Class | Before and after | Variants | Spec | Self-check | Detector again | Same fault elsewhere | State |
| Q-01 | fix | error 1 | save rejects: 200, now 503 | V74 5/5 | docs/webhooks §2 | clean | quiet | 3=2+1+0 | <sha> |
| Q-09 | fix | error 2 | | | spec against test:31 | | | | SPEC_CONFLICT |
```

No proof, a flagged self-check or a detector that still speaks: not closed. Handed-off rows are closed by the command they went to. Re-run `/quality-audit` on the touched files: no earlier finding may still show, and the verdict may not get worse.

`Status: COMPLETE` only when every BLOCKER and HIGH is closed, handed off or waiting on a named decision. End with `## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, each with its line, fix and check, and each decision the user owes ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). A class seen in two audits: propose the rule or gate that refuses it.
