# `/audit` in each tool

The command is `commands/audit.md`; its rare cases are in `templates/snippets/audit-full.md`. General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**Copy:** the command and its snippet, plus the agents and skills it names.

**Install:** `validate-audit-artifacts.sh` (`-q` from a hook), `audit-parallel.sh`, `parallel-fan-out.sh`.

**Files:** `ai/audit/findings.md`, `plan.md`, `decisions.md`, `ledger.md`, `findings/<id>.md`, `progress.md`, `final-report.md`, and `assessment.md` for `--assess`.

A copy must keep:

- **One ranking over all eight axes**, by what it costs at the target load, how much it touches, and the cost of the fix. Separate audits put one after the other are not `/audit`.
- **Every file is read whole before any question is put**, and every note is refuted before it is reported.
- Only P2 and P4 fixes may run side by side. P0, P1 and P3 go one at a time.
- Each P0 to P2 finding has `path:line` and a number that is measured, or marked as an estimate. A P0 says how it fails under load.
- `--plan-only` and `--assess` change no code.

**A tool with no agents:** one session reads every file whole, then puts each axis's questions, refutes, writes the findings to the file, and ranks at the end. A large repo is split by files, not by axes, one part after the other. Look again after each tier.
