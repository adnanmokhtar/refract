# What is in `.claude/`

Each command, agent, skill and rule says in its own first lines when to use it; list them with `ls`.

| Folder | What it holds |
|---|---|
| `commands/` | what a person types: `/fix-bug`, `/add-feature`, `/ship`, … Without a name, say it in plain words or use `/do` |
| `agents/` | readers and writers a command calls. A reader never edits. `verifier` judges a change with fresh eyes |
| `skills/` | one method each, opened when its description fits the work; `scripts/` beside a page is run, not read |
| `rules/` | with no `paths:`, loaded every session; with `paths:`, loaded when a matching file is read or edited (`rules/README.md`) |
| `lenses/` | short question lists a reviewer is handed |
| `templates/` | shared pages the others point at |
| `plans/` | plans written by `--plan`, for `/execute-plan` and `/verify-plan` |
| `scripts/` | tools the commands call. Each prints its usage |
| `settings.json` | what is allowed, what is denied, which hook runs when. Never remove a line from the deny list |

## Hooks

They run by themselves. A hook that refuses says why and what to do instead: follow it, never go around it. To turn one off, a person creates its file in `.claude/`.

| Hook | When | What it does | Turn off |
|---|---|---|---|
| `pre-edit-guard` | before an edit | refuses `.env`, keys, lock files, generated and build output, the hooks themselves | `.no-pre-edit-guard` |
| `secret-scan` | before an edit | refuses text that holds a credential | `.no-secret-scan` |
| `test-lock` | before an edit | a run's agreed tests change only by `lock-acceptance.sh --amend`; dropping or loosening one is a person's act | `.no-test-lock` |
| `artifact-ownership` | before an edit | one writer for each file of a run | `.no-artifact-ownership` |
| `inject-path-rules` | before an edit | shows the rule that governs the file, once a session | `.no-path-rules` |
| `inject-blast-radius` | before an edit | says how many files import this one, when five or more do | `.no-blast-radius` |
| `module-boundaries` | before an edit | refuses an import that crosses a boundary declared in `ai/modules.md` | `.no-module-boundaries` |
| `guard-destructive` | before a shell command | refuses a push to a protected branch, force push, wide deletes, `DROP`, `DELETE` with no `WHERE` | `.no-guard-destructive` |
| `guard-irreversible` | before a shell command | asks before a change to a remote system: deploy, cluster, cloud, live database, release tag | `.no-guard-irreversible` |
| `test-lane` | before a shell command | heavy test runs and type checks wait their turn, each in its own lane: `.claude/hooks/test-lane.sh run '<command>'`. One named test file and a lint are free | `.no-test-lane` |
| `card-record-gate` | before a PR or a card move | refuses a card whose record is not complete | `.no-card-record-gate` |
| `questions-gate` | before a file is sent or posted, and at the end of a turn | refuses questions, and "shall I fix it?", that nobody looked up first | `.no-questions-gate` |
| `judge-bash-guard` | before a judge's command | a judge reads and tests, and gets paths, never the builder's story | `.no-judge-guard` |
| `agent-clock` | before a tester's or reader's call | a tester is stopped at its minutes (10, or 40 for an expert's round), a reader is told once at ten. Numbers: `minutes` in `testing.json` | `.no-agent-clock` |
| `post-edit-check`, `format-on-save` | after an edit | lints and formats the file; no lint where `testing.json` names a `card` check, which lints once | `.no-format` |
| `auto-test` | after an edit | runs the matching test. Off until `.auto-test` exists | – |
| `record-edit` | after an edit | notes files edited in other worktrees, for `verify-gate` | – |
| `persist-verdict`, `persist-review` | a judge ends | checks its answer and saves it signed | – |
| `readers-gate` | the turn ends | stops once when money, access or database code changed and its specialist never read it, or a change above a line was never used by `app-tester` | `.no-readers-gate` |
| `verify-gate`, `update-session-log` | the turn ends | runs the tests a change needs; adds a line to the session log | `.no-verify-gate` |
| `precompact-handoff` | before a compaction | saves where the run stands; `session-start` gives it back | `.no-precompact-handoff` |
| `post-commit-learn`, `post-merge-learn` | after a commit or a merge | queue what is worth writing down, for `/learn-from-task` | – |
| `session-start` | a session opens, and after each compaction | branch, last commits, the project's digest; whole, the files `.claude/read-first` names (one path a line, about 38,000 characters in all) | – |
| `recall-inject` | a person writes, or a file is about to be opened | shows the rules, cards and decisions that name the file, once a session; says what the team asked to be minded about it (`.claude/remember.json`), and asks where a thing they teach will live; with `.recall`, points at matching notes too | `.no-remember` |
| `notify` | Claude needs you | a system notification | – |

`_edit-root.sh` is shared code for the hooks above. Settings by environment: `CLAUDE_PROTECTED_BRANCHES`, `CLAUDE_TEST_LANE_SLOTS`, `CLAUDE_TEST_LANE_MIN_FREE`, `BR_MIN`; the rest are in each hook's header.

## What breaks if I change this file?

`python3 ~/.claude/scripts/build-graph.py --corpus=project --repo=. --who-breaks <path>` answers from the real imports. `--neighbors`, `--path A B` and `--central` answer the rest. An empty answer means no import was resolved, not that it is safe.
