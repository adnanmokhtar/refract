# `/optimize` in each tool

The command is `commands/optimize.md`. General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**Copy:** the command and `templates/snippets/optimize-full.md`, with the skills `architectural-diagnosis`, `refactoring-sweep`, `test-shield`, `characterize` and `smoke-verify`, and the detector skills its question table names.

**Install:** `validate-optimize-artifacts.sh`, `optimize-parallel.sh`, `parallel-fan-out.sh`.

**Files:** `ai/optimize/_architecture-decisions.md`, `decisions.md`, `ledger.md`, `findings/<id>.md`, `_coverage-baseline`, `progress.md`, `final-report.md`.

A copy must keep:

- **Structure first.** The diagnosis is written before any fix, because one structure fix can remove many small findings. Then look again.
- **The person picks each structure move.** Each one is a card, and only what was picked is built.
- Behaviour is recorded before the first edit and compared at the end (`behavior-diff.py --gate=G14`). Not possible: `Behaviour: not characterized (<reason>)`.
- **A speed row has `baseline:` and `after:`**, both measured. No numbers, no claim.
- Test coverage does not fall.
- The app was started: `boot-check: pass`, or `skipped(<reason>)` and the same under `Not validated:`.

**A tool with no agents:** the session writes the diagnosis itself. The script checks that the file is complete and has evidence; it cannot tell whether the diagnosis is right. Say so in the report.
