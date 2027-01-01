---
purpose: How much a build run tests on this machine. One word from the person running it, read by every build command and by /task, with the commands supplied by the project's .claude/testing.json.
---

# Test level: how much this run tests here

**Every level writes the tests the command requires.** The level decides only which of the project's test commands run on
this machine before the work is handed on.

| Said at the end of the request | Level | Runs here |
|---|---|---|
| nothing | testing.json's `default`, else `stage2` | the tests the change reaches, against the base ref |
| «جاهز» · `ready` | `ready` | stage 1 (lint, format, typecheck, build), then stage 2; green on the committed tree, a mark on that commit lets CI skip it |
| «من غير تيست» · `no-test` | `no-test` | nothing |
| «تيست كامل» · `full test` · `--test=full` | `full` | the project's full run, **only when named** |

`--no-comment` / «من غير كومنت» is read in the same pass, for commands that post to a tracker or a PR. `--test=once` («مرة
واحدة», «التيست في الاخر») is `/task`'s: a batch is tested once, joined, after its cards.

## Resolve it: first, before Generate

1. `python3 .claude/scripts/test-level.py words --prose <the request>` (`~/.claude/scripts/` where the project has no copy) reads
   the words from the **end** of the request and returns `{level, comment, rest}`. Two levels at once exits 2: ask which.
   From `/task` the level arrives as `--test=<level>`.
2. Say it as the run's first line: `Test level: ready (from «جاهز»)`, or `Test level: stage2 (default)`.
3. `test-level.py set <level>` in the worktree the work is built in. It copies `envFiles` there and refuses when one is missing;
   the Stop gate then runs the same stages. `test-level.py clear` when the run ends.
4. **No `.claude/testing.json`** → `Test level: not configured — this command's own test step applies`.

## Run it: once the change is complete and committed

`python3 .claude/scripts/test-level.py run` prints one line: `tests: stage 1 + stage 2 — PASS`, `tests: stage 2 — FAIL at stage 2`,
`tests: none on this machine (no-test)`.

- **A red stage stops the task.** Fix the cause and run it again, or report the failure. Never open a PR, move a card or
  report success over a red stage.
- **Never raise the level yourself.** A missing stage is reported (`not configured: stage 1`), never replaced by the whole
  suite.
- **A command's own "run all tests" step is this step** when the project has `testing.json`.
- **A change to tools, rules or tests runs the level too:** whole-tree rules break on the new file itself.
- **While writing**, run only the test in hand. Under `no-test` one exception stands: `/fix-bug`'s regression test still runs
  red before the fix and green after, through `test-lane.sh record` ([`fix-bug-core.md`](fix-bug-core.md)).
- **The ready mark goes on the commit, never on the PR,** in this order, after a green `ready` run on a clean tree:
  (1) an open PR that is ready for review becomes a draft (`gh pr ready <n> --undo`); (2) push; (3) `test-level.py mark`;
  (4) open the PR, or `gh pr ready <n>` again. A failed push or a refused mark still ends with step 4: CI then runs stage 1.

## Close the standards gate honestly

A row whose evidence is "a test that ran green" is `MET` only on a run at this level. Under `no-test`, or for a stage with no
command, it is `SKIPPED — unverified: <the stage 2 command>` and the run ends **INCOMPLETE (tests not run by request)**.

## Report: to the person, never to the tracker or the PR

One line per task in the run's output. Nothing about local testing goes in a PR body, a PR comment or a tracker comment.

## Config: `.claude/testing.json`

```json
{
  "stage1": "<the routine checks: lint, format, typecheck, build>",
  "stage2": "<the tests the change since <base> reaches; <base> is replaced>",
  "full":   "<the full run>",
  "card":   "<one command that runs a card's own checks>",
  "cardPassed": "<exits 0 when they passed on HEAD; the PR gate asks it>",
  "rulesFor": "<given paths: the project's rules on them and the room left; `card-file.py ready` shows it>",
  "touches": "<given files, classes, fields: one '- ' line for each door, writer and reader; `card-file.py touches` asks it>",
  "reached": "<given the base and the card's file, once the code is committed: one '- ' line for each part of the product the code reaches and the file does not name; `card-file.py check` asks it>",
  "measure": {"files": "<regex: the files that read data>", "say": "<the command that shows what a read costs as the data grows>"},
  "joined": "<the one test of several cards joined onto <base>; else stage2>",
  "prepare": "<makes a new worktree ready to test>",
  "generated": {"paths": ["<a file the project generates>"], "write": "<the command that writes them>"},
  "readyStatus": "tested-locally",
  "base": "origin/main",
  "default": "ready",
  "envFiles": ["<a file the tests need and git ignores, e.g. api/.env>"]
}
```

`base` defaults to `task-flow.json`'s `git.branchFrom`, then `origin/main`. `default` is `stage2`, `ready` or `no-test`, never `full`.
`envFiles` are paths from the folder that holds `.claude`; an existing one is never overwritten. `card` (`/task` § 4) runs side by
side on the changed files; no level runs it. `joined`, `prepare` and `generated` are `join-cards.py`'s. For speed let the type check go on from its last run (TypeScript: `incremental`
with a `tsBuildInfoFile` in an ignored folder, only in the config that emits nothing).

## The CI side: the project's, set up once

One small job that always runs. Never skip a required job by a label's `if:` (it reports success with nothing run), and never
use `[skip ci]` or a paths filter on a required workflow (it stays pending). The mark is an honour system: anyone with write
access can post one.

```yaml
on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
jobs:
  checks:
    if: github.event.pull_request.draft == false
    runs-on: ubuntu-latest
    steps:
      - id: mark
        env: { GH_TOKEN: "${{ github.token }}" }
        run: |
          ok=$(gh api "repos/${{ github.repository }}/commits/${{ github.event.pull_request.head.sha }}/statuses" \
               --jq '[.[] | select(.context=="tested-locally" and .state=="success")] | length')
          echo "skip=$([ "$ok" -gt 0 ] && echo true || echo false)" >> "$GITHUB_OUTPUT"
      - if: steps.mark.outputs.skip != 'true'
        uses: actions/checkout@v4
      - if: steps.mark.outputs.skip != 'true'
        run: <stage 1: the same command as testing.json>
```
