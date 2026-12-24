---
name: test-shield
description: "Use before a refactor, a clean-up or a speed change to code whose tests may be thin (\"is this safe to refactor\", \"pin this before we change it\"). Finds the branches the change will touch that no test covers and pins today's behaviour with a test first, or blocks that change. Run by /optimize, /audit and /refactor."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: test-shield

"Behaviour kept, tests green" proves nothing about a branch no test runs. Before a change that must keep behaviour (refactor, clean-up, dedupe, cache, parallel calls), pin that branch, so any difference turns a test red.

**Never for a change that corrects behaviour.** A pin records today's behaviour, faults included, so it would lock the fault in. Skip these with `shield: skipped (behaviour-changing: <class>)` and prove them with a test that fails first (`/quality-fix`, or the fix command that owns them): everything in `error-handling-scan` and `correctness-smell-scan`, an unchecked boundary value (`type-safety-scan` §1), a dead check meant to refuse something (`dead-code-scan` §3), copies that disagree (`duplication-scan` §1, §2), any security fix. New code has nothing to pin.

## Steps

1. **List the branches** the change will touch, from the finding or plan. Drop the behaviour-changing ones as above.
2. **Measure coverage** of those files with the project's own command (`ai/stack.md` § Scripts), through `coverage-gap` (`.claude/skills/coverage-gap/SKILL.md`) when the testing pack is installed. This number is the floor the change may not drop below.
3. **For each touched branch with no test:** write one, with `/add-test` when installed, else in the project's own test style. Real input in, today's output and side effects asserted, faults included. A fault you see is reported, not corrected here.
4. **Prove the pin holds:** green now, and red when you break that branch by one line. Undo the break. A pin that stays green on broken code is not a pin.
5. **Cannot be pinned** (only an outside effect, not repeatable): try a fake for the outside part or a fixed clock first. Still no: `status: blocked` with the reason, and the change to that branch does not happen.

Only when every touched branch is covered may the change start.

## Without the testing pack or a coverage tool

Never skip in silence: a skipped shield reads as "covered".

- No skill, but a coverage flag exists (`--coverage`, `--cov`, `-cover`): run it, and compare its unhit lines with your list by hand. Equally strong.
- No coverage tool: search the tests for each touched name. No mention means not covered. A mention is only a hint: mark it `shielded [grep-only]`, and let step 4 settle it.
- No test runner at all: `blocked [unshieldable]`, never `applied`.

Say which replacement you used (`inline:coverage-gap`, `manual-characterization`).

## Report

```
| Branch | Covered before | Pin | Broken by one line | State |
| <path:line> | no | <test file::name> | red | shielded |
| <path:line> | no | | | blocked: <reason> |
```

Measure again after writing the pins; do not assume. After the change: the same pins, unedited, green, coverage not lower, then [`smoke-verify`](../smoke-verify/SKILL.md).
