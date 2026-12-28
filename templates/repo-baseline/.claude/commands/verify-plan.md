---
description: "Checks that what was built matches a plan a `--plan` run wrote: outputs, constraints, verification, staleness, with a line or a test for each, and an independent verdict on the goal. Read-only: reports drift, never fixes it."
allowed-tools: [Read, Grep, Glob, Bash, Task]
---

# /verify-plan <plan-file> | --latest | --plan-id <id>

The plan file is the contract; whoever built it (any tool, model or person), this says whether the tree matches. `--latest` takes the newest plan in `.claude/plans/`.

**It writes nothing**, not even the plan's `## Status`, and holds no Edit tool on purpose: a verifier that ticks the boxes it grades is grading its own marks. It *prints* a `## Verify run` entry (time, verdict, the ✓/⚠/✗ list); `/execute-plan` appends that verbatim, or the user does. `Bash` is for the plan's own commands and read-only `git`, never a redirect into the plan or `ai/`.

## Halt

- A mandatory section is missing (`## Goal`, `## Context`, `## Inputs`, `## Outputs`, `## Constraints`, `## Steps`, `## Verification`, `## Status`), or no Plan ID or timestamp: "plan format invalid; regenerate via `<command> --plan`". `## Approach` and `## Known unknowns` are optional: neither their presence nor their absence fails a plan.
- The plan's project is not the one in `.claude/codebase-profile.md`: wrong working directory.

## The audit

- **Each Output:** CREATE exists, was added after the plan's time and holds what was described; MODIFY changed after it, and in the way described; DELETE is gone, with no caller left.
- **Each Constraint:** find the search or diff that would show it broken ("no new dependency" → the manifests against git at the plan's time) and run it. One no search can settle ("don't break UX") → ⚠ `manual review required`, with what to look at.
- **Each Verification command:** run it. One that needs a person's input → ⚠; ask the user to run it and report.
- **Staleness:** a touched file changed after the plan's time by a commit that does not cite its Plan ID → ⚠.
- **Scope creep:** a file or behaviour the plan does not mention is named.

✓ needs a `<file:line>` or a passing test's name. A ticked box, or "looks done", without one is ⚠ deviated.

## The Goal is judged by `@verifier`, not here

The session running this is usually the one that built the plan. Dispatch `@verifier`, mode `acceptance`, with a [delegation brief](../templates/snippets/delegation-brief.md):

- the plan carries `Run: <run-id>` → `run_id: <run-id>`, `contract: ai/runs/<run-id>/acceptance.json`;
- otherwise → `run_id: plan-<Plan ID>`, `contract: <the plan file>`: it grades the `## Goal` acceptance criterion and each `## Verification` command as AC-001, AC-002, …

Never pass the executor's summary, the ticked boxes or commit messages. `persist-verdict.sh` writes `ai/runs/<run_id>/verdict.json`; read that file. Verifier not installed → `UNREVIEWED(goal)`, and the verdict cannot be FULFILLED.

## Verdict

- **PLAN FULFILLED**: every output, constraint and command ✓, no staleness flag, no scope creep, **and** the verifier's fresh, signed verdict says `PASS`.
- **PLAN DRIFTED**: an output partial or missing, an item ⚠, a staleness flag, the verifier at CONCERNS, or everything landed and the acceptance criterion is not observably true.
- **PLAN VIOLATED**: a constraint or a verification command failed, or the verifier says FAIL. Halt, with specifics.

## Output

```
VERIFY PLAN: <plan-id> — <summary from the plan>
Generated:   <timestamp> (age <…>)   Project: <name> ✓

Outputs (<n> expected):
  ✓ CREATE <path> — <file:line or test>
  ⚠ MODIFY <path> — changed, but not as described: <details>
  ✗ CREATE <path> — does not exist
Constraints (<n>):
  ✗ <constraint> — VIOLATION: <details>
Verification:
  ✗ <cmd> — exit <code>: <stderr>
Staleness:
  ⚠ <path> — 2 commits after the plan (a1b2c3, d4e5f6)
Not in the plan: <file> | none
Goal verdict:    ai/runs/<run_id>/verdict.json — PASS | FAIL | CONCERNS (verifier, fresh)

Verdict: PLAN FULFILLED | PLAN DRIFTED | PLAN VIOLATED
```

Then print, for the writer to apply: the `## Verify run` entry, and

- fulfilled: archive the plan to `.claude/plans/_archive/`;
- drifted: a `## Drift notes` section (what and why) and an `ai/dynamic/feedback-learned.md` entry; the user picks `/execute-plan <file>` to close the gaps, or `<command> --plan` to plan again;
- violated: an `ai/failures/_index.md` entry (`ai/dynamic/decisions-pending.md` when not yet proven); remove the violation, or write the ADR that allows it.
