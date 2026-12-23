# `/refactor` in each tool

The command is `commands/refactor.md`, with the versions in the code-quality, backend, frontend and mobile packs. General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**Copy:** the command, the skills `refactoring-sweep` and `characterize`, and the agent `refactorer`.

**Install:** `validate-refactor-artifacts.sh`, `baseline-capture.sh`, `behavior-diff.py`. There is no parallel script: `/refactor` works on a named target, and a whole project is `/optimize`.

**Files:** `ai/refactor/ledger.md`, `findings/<id>.md`, `progress.md`, and `final-report.md` after a run over several files.

A copy must keep:

- What the code does stays the same.
- Only the ten moves in the command. Any other goes to `/optimize`, and the check refuses it.
- Today's behaviour is recorded before the first edit, and `behavior-diff.py --gate=G14` proves it unchanged after. Not installed: the report says `Behaviour: not characterized (<reason>)`, never "preserved".
