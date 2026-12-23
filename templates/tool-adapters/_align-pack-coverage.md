# The align pack in each tool

Open this page when a project has the align pack and another tool than Claude Code. How that tool names a command or skill is on its own page; what a tool without agents or skills does is in [`_orchestration-sync.md`](_orchestration-sync.md).

## Copy all of it

| Part | What |
|---|---|
| Rule, all three files | `rules/align-discipline.md`, `references/align-discipline-catalogue.md`, `references/align-discipline-procedures.md` |
| Commands | `/align`, and the pack's 13: scan, plan, phase, gate, fast, recheck, status, final, rollback, park, unpark, promote-tier, replan |
| Skills, each with its `scripts/` | `align-detect`, `convention-oracle`, `wrapper-adoption-scan`, `naming-layout-scan`, `convention-ratchet-scan`, `find-and-align` |
| Agents | `align-evidence-auditor`, `align-idiom-auditor`, `align-gate-auditor`, `align-ledger-auditor` |
| Scripts to install | `validate-align-artifacts.sh`, `align-parallel.sh`, `parallel-fan-out.sh` |

### Rule-bundle requirement

The rule is only the short part and points at the other two. Copy the three together, so its links work. Never paste the two into the rule: it is loaded every session.

A tool with no skills still gets the six `SKILL.md` files and their scripts, as pages to read.

## Adapter responsibilities

1. Copy the rule, commands, skills and agents whole. Do not shorten them.
2. Install the scripts, and run the check on edits under `ai/align/` where the tool has an edit hook. Otherwise in `.husky/pre-commit` or CI.
3. `/align` stays simple for the person: no phase names, stops or decision records in its answer. Its state is in `ai/align/progress.md`, so work goes on in the next session.
4. `/align-recheck` needs no plan and no ledger. Do not add that check. It works out what the person means by "the sidebar"; it does not search for the word.
5. **Never block on an empty `_extracted-idioms.md`.** The rules are then read from `codebase-profile.md`, then `ai/conventions.md`. None declared: each class prints `N/A (no declared convention)`, and the person is told about `/setup-project --refine`.
6. A tool with little support still gets the pack. Say what is missing.

## What must not get lost

- `/align` enforces a rule that is written down. Each finding quotes the rule and where it stands. No quote, no finding.
- A security, speed, database or code-quality finding that has its own pack is handed over, not closed here.
- **A visible change needs a person's approval**, written by that person in the record, and not in the commit that makes the change.
- Checks that need judgement or a running app are done by the agent, not by a script: every row closed, tools and start-up green at HEAD, no visible difference. A tool that did not do one writes `NOT RUN`, which is never a pass.
- A missing lint tool is `blocked (<tool>)`, with a plain search in its place. Never `npx -y`.
