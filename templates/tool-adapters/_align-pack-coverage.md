# The align pack in each tool

How a tool names a command or skill is on its own page; one without agents or skills: [`_orchestration-sync.md`](_orchestration-sync.md).

## Copy all of it, whole

| Part | What |
|---|---|
| Rule and its long sheet | `rules/align-discipline.md`, `templates/snippets/align-discipline-full.md`. Not `references/`: those are examples for pack authors |
| Patterns | `ai-patterns/align-ledger.md`, `ai-patterns/align-guardrails.md` |
| Commands | `/align`, and the pack's 13: scan, plan, phase, gate, fast, recheck, status, final, rollback, park, unpark, promote-tier, replan |
| Skills, each with its `scripts/` | `align-detect`, `convention-oracle`, `wrapper-adoption-scan`, `naming-layout-scan`, `convention-ratchet-scan`, `find-and-align`. A tool with no skills gets them as pages to read |
| Agents | `align-evidence-auditor`, `align-idiom-auditor`, `align-gate-auditor`, `align-ledger-auditor` |
| Scripts to install | `validate-align-artifacts.sh`, `align-parallel.sh`, `parallel-fan-out.sh` |

### Rule-bundle requirement

The rule points at its long sheet: copy the sheet with it, so the link works. Never paste it into the rule, which loads every session.

## What a copy keeps

1. The check runs on edits under `ai/align/` where the tool has an edit hook, else in `.husky/pre-commit` or CI. A tool that only reads rules also runs `align-sweep-gate.py` (skill `find-and-align`) by hand.
2. `/align` stays simple for the person: no phase names, stops or decision records in its answer. Its state is `ai/align/ledger.md`, so the next session goes on from it; `progress.md` is only a view.
3. `/align-recheck` needs no plan and no ledger: do not add that check. It works out what the person means by "the sidebar"; it does not search for the word.
4. **Never block on an empty `_extracted-idioms.md`.** The rules are then read from `codebase-profile.md`, then `ai/conventions.md`. None declared: each class prints `N/A (no declared convention)`, and the person is told about `/setup-project --refine`.
5. Each finding quotes the written rule and where it stands. No quote, no finding.
6. A security, speed, database or code-quality finding that has its own pack is handed over, not closed here.
7. **A visible change needs a person's approval**, written by that person in the record, and not in the commit that makes the change.
8. Checks that need judgement or a running app are done by the agent: every row closed, tools and start-up green at HEAD, no visible difference. One not done is `NOT RUN`, never a pass.
9. A missing lint tool is `blocked (<tool>)`, with a plain search in its place. Never `npx -y`.
10. A tool with little support still gets the pack, and the page says what is missing.
