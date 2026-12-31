# The hooks, and what a copy of each must keep

One row per hook wired in `.claude/settings.json`. Each tool's page § Hooks names the event.

## Writing the wrapper

The scripts in `.claude/hooks/` read Claude Code's JSON on stdin and answer in its format; every other tool sends other field names. So each hook gets a small wrapper:

1. Read the tool's JSON. Pass on the command, or the file path **and the new text**, in Claude Code's field names (`tool_input.command`, `tool_input.file_path`, `tool_input.content` or `new_string`).
2. Run the script. Exit 2 means block; the reason is on stderr.
3. Answer in the tool's own way to block, or to add text.
4. Check the time unit (seconds or milliseconds).

The repo may lose `.claude/`: copy the scripts into the tool's own folder. Then fire each hook once with a payload that must be blocked. Never wire a text-only hook to an event whose output the tool throws away: a gap written down is better than a hook that does nothing.

## The rows

| Hook | What it does | Keep in a copy | If the tool cannot |
|---|---|---|---|
| `guard-destructive` | blocks destructive shell commands | the block | the person approves shell commands |
| `guard-irreversible` | infrastructure apply or destroy, cluster changes, production deploy, migration on a non-local database and release tag wait for a person | plan, diff, dry-run and local steps pass | the person runs these steps |
| `pre-edit-guard` | blocks writes to `.env`, lock files, generated files | the block | `.husky/pre-commit` |
| `secret-scan` | blocks a write that adds a secret | the new text, not the path | gitleaks in `.husky/pre-commit` |
| `module-boundaries` | refuses an import across a boundary in `ai/modules.md` | the new text, not the file on disk | `.husky/pre-commit` |
| `test-lane` | one heavy test run per machine at a time | the reason carries its `test-lane.sh run '<cmd>'` line; one-file tests, lint and type checks pass | run suites through that line by hand |
| `test-lock` | locked acceptance tests and hook-written records cannot be edited; no session reopens the lock | the block, on edits and on shell | `gate-check.py` G0 checks the hashes at the end and in CI |
| `post-edit-check` | lint and type check of the edited file | failures reach the model | `.husky/pre-commit` |
| `format-on-save` | formats the edited file | never blocks | `.husky/pre-commit` |
| `auto-test` | runs the matching test; on only with `.claude/.auto-test` | the marker | run it by hand |
| `record-edit` | notes files edited in another git worktree, by Claude Code session | not needed outside Claude Code | nothing |
| `inject-path-rules` | shows the scoped rule for the edited path | not needed where the tool scopes rules by path | write the rule as a general one and say so |
| `inject-blast-radius` | shows who imports the edited file | per edit; useless at session start | rule 6 of the block in `AGENTS.md`: the agent runs the command |
| `readers-gate` | when the work ends, asks once for the specialist of a money, access or schema change nobody sent, and for `app-tester` on a change above a line (`card-file.py unread`) | the block, with the reader and its files | run `python3 .claude/scripts/card-file.py team --base=<base>` before the report: it names who reads the change |
| `agent-clock` | stops a tester at its minutes, tells a reader once at ten | only where the payload names the agent | its page says the minutes: say it is not enforced |
| `verify-gate` | runs `.claude/scripts/gate-check.py --local` when the work ends, blocks on a FAIL | the block, with the FAIL lines | `.husky/pre-commit` and CI run it |
| `judge-bash-guard` | a judge agent may test and read, not write | only where the payload names the agent | say it is not enforced |
| `artifact-ownership` | one writer per file of a delivery run | rules for the main session always; per role only where the payload names the agent | say it is not enforced |
| `persist-verdict`, `persist-review` | save the judge's and reviewer's result under `ai/runs/<run>/` | the final message goes to `.claude/scripts/refract_records.py`; never written by the model | `gate-check.py` reports the verdict missing, never passed |
| `card-record-gate` | no PR for a `/task` card whose record does not hold | cannot be copied: it reads Claude Code's own transcripts | run `requirements-check.py <record> --record-only` before the PR |
| `questions-gate` | no file that asks questions leaves, and no turn ends on "shall I fix it?", before a second reader looked it up | cannot be copied: it hangs on Claude Code's own send-a-file tool | run `questions-check.py --sending <file>` before sending |
| `precompact-handoff` | writes the open run's state before a compaction | always exits 0 | `python3 .claude/scripts/run-handoff.py write </dev/null` by hand |
| `session-start` | shows the digest, status and open findings; whole, the files `.claude/read-first` names | text reaches the model | the main file says: read `ai/status.md` first, and those files |
| `update-session-log` | adds a line to `ai/dynamic/session-log.md` | nothing blocks | skip |
| `notify` | desktop notice when the agent waits | nothing blocks | skip |

`recall-inject`: [`_memory-recall-coverage.md`](_memory-recall-coverage.md).

Whatever the tool: CI runs `gate-check.py`, and a gap is one line under "Driver-dependent safety" in the tool's main file.
