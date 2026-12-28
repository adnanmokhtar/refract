# `/refactor` in each tool

General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**Copy:** `commands/refactor.md` and the versions in the code-quality, backend, frontend and mobile packs, the skills `refactoring-sweep` and `characterize`, the agent `refactorer`.
**Install:** `validate-refactor-artifacts.sh`, `baseline-capture.sh`, `behavior-diff.py`. No parallel script: a whole project is `/optimize`.
**Files:** `ai/refactor/ledger.md`, `findings/<id>.md`, `progress.md`, and `final-report.md` after a run over several files.

A copy must keep:

- Only the ten moves in the command. Any other goes to `/optimize`, and the check refuses it.
- Today's behaviour is recorded before the first edit, and `behavior-diff.py --gate=G14` proves it unchanged after. Not installed: `Behaviour: not characterized (<reason>)`, never "preserved".
