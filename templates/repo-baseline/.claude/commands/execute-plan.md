---
description: "Builds a saved plan file (written by `<command> --plan`, another tool or a person) exactly as it says: its outputs, steps and constraints, then its verification and `/verify-plan`. Use when there is a plan in `.claude/plans/` to carry out. Not for writing a plan (`<command> --plan`) or only checking one (`/verify-plan`)."
allowed-tools: [Read, Grep, Glob, Bash, Edit, Write, Task, Skill]
---

# /execute-plan <plan-file> | --latest | --plan-id <id> [--dry-run] [--allow-dirty] [--no-verify]

**The plan file is the contract.** Build what it says and nothing else: no new design, no better idea on the way, no file outside `## Outputs`. A plan that is wrong is halted and said, never quietly worked round. `--latest` takes the newest plan in `.claude/plans/` that is not fulfilled yet.

## Halt before any edit

- A mandatory section is missing (`## Goal`, `## Context`, `## Inputs`, `## Outputs`, `## Constraints`, `## Steps`, `## Verification`, `## Status`), or there is no Plan ID: "plan malformed; regenerate via `<command> --plan`". `## Approach` and `## Known unknowns` are optional, and the place of a section does not matter.
- The plan's project is not the one in `.claude/codebase-profile.md`: wrong working directory.
- A Step would break a Constraint: name both. The user plans again or writes the decision that allows it.
- **Uncommitted changes touch an Output path:** the commits would carry someone's other work. The user commits it or uses a fresh worktree; never `git stash`, since one stash serves every worktree. `--allow-dirty` accepts the mix.
- **The plan is stale:** `git log` on each Output path shows a commit after the plan's time that does not cite its Plan ID. Show the commits and ask: go on, plan again, or stop. This is the fault that breaks most silently.

`--dry-run` prints the order of work, the file operations, any staleness and the verification commands, and changes nothing.

## Build

- **A second run resumes.** An Output already `[x]` in `## Status` is checked (it exists, its constraints hold) and skipped; its commits are never redone.
- **Read first:** every file in `## Inputs`, each file you will modify or delete even when the plan does not list it, and the callers of what is deleted.
- **Order:** the Steps, with what others need first, and callers removed before their target. Independent groups of Outputs go to sub-agents at the same time, on `model: sonnet` unless the environment or the user set another; the session keeps its own model.
- **A sub-agent's brief** holds the `## Context`, the Inputs it needs, its Outputs and their Steps, and **all** the Constraints. When the plan serves a card, also the numbered lines of `requirements.md` its Outputs serve (`.claude/templates/snippets/study-before-build.md` § 6). It returns `<file:line>` for each edit, and each requirement line as `built` (with its test) or as a question. A line it thinks is covered elsewhere is a question too, never a note.
- **A `## Known unknowns` row:**
  - `Decide first:` is a decision card (`.claude/templates/snippets/decide-before-change.md` § 8), settled by the project's `askPolicy` (`.claude/templates/snippets/ask-policy.md` § 3): under `technical: decide` a technical card takes its `Recommend:` line, is written to the card's store as decided by the run, and is listed in the run's decisions (§ 5 there). Under `technical: ask`, and always for a business card or a § 6 one, it is reported as open and nothing in it is built.
  - Any other row: use the criterion the plan gives and log the choice with its reason. No criterion: a technical one under `technical: decide` follows the project's rules and is listed the same way; otherwise stop and ask. Never bury a choice in the code.
- One commit per Output, or per group that belongs together, citing the **Plan ID**.
- In `## Status`, tick an Output with its `<file:line>` or passing test, and add a `## Execute run` entry: time, model, commits, choices made. Where the project keeps `ai/status.md` § Recent Changes or `ai/dynamic/changelog.md`, add a line there.

## Prove it

1. Run every `## Verification` command. One red → **FAILED**, with its error, and stop. One that needs a person's input → ⚠ and ask them to run it; never count it as green.
2. **The `## Goal` criterion must be seen to be true.** Green commands show the mechanics ran, not that the aim was met.
3. A plan that serves a card closes on its requirement list (`.claude/templates/snippets/standards-gate.md`, Step 2): each line `built`, a question said to the person in this run, or `skipped` with their approval by name. A sub-agent's report is not that record.
4. A last Step of the form `/<command> --resume=<run-id>` is run with the Skill tool after all the others passed. If it cannot run, print it as `Next:`; the plan is not complete until it has run.
5. Run **`/verify-plan <file>`** (skipped only with `--no-verify`). It writes nothing, so you append its `## Verify run` entry word for word, and un-tick every box it did not report `✓ matched`.

**A halt on the way is reported whole:** what was committed (shas), what is not finished, and the way back (`git revert` over the Plan ID's commits); in the output, what never ran says `not run`. Tick only what is complete, so the next run resumes.

After the verdict: fulfilled → offer to move the plan to `.claude/plans/_archive/`. Drifted → keep it, add the printed `## Drift notes` and a line in `ai/dynamic/feedback-learned.md`, and suggest planning again, unless the only gap is that no verifier was there: then say that alone. Violated → an entry in `ai/failures/_index.md` (`ai/dynamic/decisions-pending.md` when not proven yet), and halt for the user.

## Output

```
EXECUTE PLAN: <plan-id> — <summary>      mode: normal | dry-run | resumed
Staleness:    ✓ clean | ⚠ <path> changed after the plan, user said go on
Outputs:      ✓ CREATE <path>   ✓ MODIFY <path>   ✗ DELETE <path> — <why>
Commits:      <sha> "<message> (plan <id>)"
Decided here: <choice, and why> | none
Verification: ✓ <cmd>   ✗ <cmd> — exit <code>: <stderr>
Goal:         <criterion> — seen at <where> | not met
verify-plan:  PLAN FULFILLED | PLAN DRIFTED | PLAN VIOLATED | skipped (--no-verify)

Verdict: EXECUTED + VERIFIED | EXECUTED + DRIFT | EXECUTED, NOT AUDITED | FAILED | HALTED (<reason>)
```
