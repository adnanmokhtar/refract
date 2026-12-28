---
description: "Fixes the findings of a /quality-audit report, or one by id: a failing test first for wrong behaviour, a pin first for a clean-up, then the same fault elsewhere. Needs a report or a confirmed finding. Not to look for faults (/quality-audit)."
kind: command
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /quality-fix [audit-report-path | finding-id ... | --all]

A finding is closed when its proof passes for every variant of its class and nothing that was right before broke. This command finds nothing new and fixes no guess.

## What it takes

- `## What to do next` in the newest `ai/audits/<date>-quality.md` (several: confirm which), finding ids from it, a `/test-fix` hand-off, or one finding the user states with its place, class and evidence. **None: HALT**, run `/quality-audit`.
- `git status --porcelain` must be empty, or the user's work committed on their word. Never stash. `FIX_BASE=$(git rev-parse HEAD)`.
- BLOCKER first, then down; a shared helper before its callers.
- An expected value comes from the spec, never from what the code returns today.
- Elsewhere: one bug outside an audit `/fix-bug`; a project clean-up `/optimize`. Rows tagged `security-class`, `data-class` or `resilience-class` go to that pack's fix command when it is installed, else they are fixed here.

## Stop and ask first

List it, ask, and go on with the rest (when to ask: [`ask-policy.md`](../../../snippets/ask-policy.md)):

- A public contract changes: status code, body, exported signature, event or file format, fail-open to fail-closed, a name others may use.
- Data changes: stored format, migration, backfill, rounding mode or point, business time zone, enum numbers.
- A dependency is added or removed.
- **An existing test pins the fault** (`SPEC_CONFLICT`): quote the spec and the test, say which the spec supports, touch neither. A test locked by an acceptance contract is never edited here.
- A repo-wide switch: strictness or a rule turned on everywhere, any CI change.

## Two lanes

**Behaviour changes on purpose: failing test first.** All of `error-handling-scan` and `correctness-smell-scan`; `type-safety-scan` §1 to §3; a suppression over a live bug (`suppression-scan` §2); a check that never ran (`dead-code-scan` §3); copies that disagree (`duplication-scan` §1, §2). Never pin today's behaviour first: that locks the fault in.

**Behaviour stays: pin first, then measure.** `type-safety-scan` §4; blanket or stale suppressions and rules off (`suppression-scan` §1, §3). Unused files, exports, flags and disabled code, clones a change added, every `architectural-diagnosis` row: hand to `/simplify` (a diff), `/refactor` (one target) or `/optimize` (several), with the finding and its proof.

## For each finding

1. **Verify again** ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Unconfirmed: run its settling test first.
2. **Prove before any edit.** Failing first: a test at the real entry point with the reported input fails **for the stated reason**; paste the line. It passes: the finding is refuted. No harness: record the input and the wrong output, mark `proof: probe`. Pin first: `test-shield`; note the number at the base.
3. **Fix the root** with the project's own piece, in the shared helper when that is where it lives: the one behaviour change the finding names. **Never a fix:** a wider catch, a retry around the fault, a suppression, a cast, a special case for the reported input, a test loosened or deleted, a limit raised, an ignore or baseline entry.
4. **Every variant passes:** the class's list in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Class variants (code quality), and V83 for any number, size, date or text the function takes. The module's own tests stay green, unedited. Clean-up: the number fell and no other rose.
5. **Run the detector again** on that place: quiet, and nothing new.
6. **Check your own diff:**
   ```bash
   python3 .claude/scripts/test-integrity.py --base="$FIX_BASE" --json   # weakened, skipped or deleted tests
   python3 .claude/scripts/oracle-check.py --base="$FIX_BASE" --json     # tests that assert nothing
   bash <suppression-scan folder>/scripts/fix-diff-check.sh "$FIX_BASE"  # assertions removed, suppressions added, tool config touched
   ```
   Exit 1 from either Python script: not closed. Exit 2: `blocked`, never clean. A changed assertion is `SPEC_CONFLICT` unless the user approved it. An added suppression or cast is reverted. Tool config may only get stricter. Scripts absent (also look in `~/.claude/templates/repo-baseline/.claude/scripts/`): read the diff for the same things and say so.
7. **The same fault elsewhere:** say the cause in one line, search it, put each hit through step 1. `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md)).

Then the project's tests once ([`test-level.md`](../../../snippets/test-level.md)); with unhandled rejections fatal if an error row closed; under two far zones if a time row closed; `smoke-verify`, type check and lint. Red reopens the finding that caused it.

**Commit** one finding at a time, only where the repository allows it: `fix(<scope>): <what is right now>` or `refactor(<scope>): …`, the pin in its own commit before. Otherwise leave it staged and say so.

## Report

Update the audit file (or a `-fix.md` beside it) with this table:

```
| Finding | Lane | Class | Before and after | Variants | Spec | Self-check | Detector again | Same fault elsewhere | State |
| Q-01 | fix | error 1 | save rejects: 200, now 503 | V74 5/5 | docs/webhooks §2 | clean | quiet | 3=2+1+0 | <sha> |
| Q-09 | fix | error 2 | | | spec against test:31 | | | | SPEC_CONFLICT |
```

No proof, a flagged self-check or a detector that still speaks: not closed. Re-run `/quality-audit` on the touched files: no earlier finding may still show, and the verdict may not get worse.

`Status: COMPLETE` only when every BLOCKER and HIGH is closed, handed off or waiting on a named decision. End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): MUST FIX, SHOULD FIX, OPTIONAL, and each decision the user owes. A class seen in two audits: propose the rule or gate that refuses it.
