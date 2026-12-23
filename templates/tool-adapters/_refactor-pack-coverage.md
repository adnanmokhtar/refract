# `/refactor` in each tool

The command is `commands/refactor.md`, with the versions in the code-quality, backend, frontend and mobile packs. General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**Copy:** the command, the skill `refactoring-sweep` and the agent `refactorer`.

**Install:** `validate-refactor-artifacts.sh`. There is no parallel script: `/refactor` works on a named target, and a whole project is `/optimize`.

**Files:** `ai/refactor/ledger.md` and `ai/refactor/findings/<id>.md`, for work over more than one sitting.

A copy must keep:

- What the code does stays the same.
- Only the ten moves in the command. Any other goes to `/optimize`, and the check refuses it.
- A branch with no test gets one before the move.
