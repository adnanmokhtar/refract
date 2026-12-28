# ai/evals

`ai/dynamic/` captures what the AI learns; `ai/evals/` grades whether it works, and catches the day a promoted rule stops working. `/eval` comes with the learning pack.

- `cases/<slug>.md`: one frozen scenario, an answer key of checkable assertions, and `guards:`, the rule, convention or pattern it protects. A promoted rule no case guards is *unguarded*: nothing proves it works. Format: `cases/_template.md`.
- `_scorecard.md`: append-only log of every run.

## Loop

A rule is promoted → `/eval --seed` writes a case stub → you fill the scenario and the answer key → `/eval` scores every case into `_scorecard.md` → a FAIL or REGRESS is appended to `ai/dynamic/learnings.md` → fix the rule or the code and run again.

- `/eval`: all cases. `--case <slug>`: one.
- `/eval --coverage`: read-only; the share of promoted knowledge that is guarded, with stale and toothless cases.
- `/eval --seed`: stubs for unguarded rules, conventions and failures.

**Manual by default**: no hook and no cron in the baseline. Once you trust the scores, a `Stop` hook may ask for `/eval` (a hook cannot run a slash command itself), or CI may fail the build when coverage or pass rate drops.

`/eval` halts with no cases rather than invent a scorecard, never edits an answer key during a scoring run, and never promotes anything.
