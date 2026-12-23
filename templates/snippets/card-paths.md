---
purpose: The three paths a feature or bug card takes under /task by its size and what it touches (small, medium, large) — who builds, what is written before the code, who reads it, how the path is set before the build, raised during it, and checked again on the real diff at the close.
---

# The three paths of a card

One chain for every card made a one-line fix pay for a design, a contract and thirteen readers. MEASURED on seven
cards of one project (2026-12): 2 h 36 to about 10 h of work each, the first whole version of the code after a
quarter of it. So the stages follow the size, and three things never change: the test that proves the change
fails first and passes on the final code; somebody who did not build it reads it; and money, permissions,
the schema and a tenant's data are never on the light path, not even for one line.

| | small | medium | large |
|---|---|---|---|
| What it is | a clear change in a known place | an ordinary feature or fix | a new system, or work that reaches many places |
| Size (`THR-REVIEW-SIZE`, changed lines of product code) | up to `small_card_lines` | up to `large_card_lines` | above it |
| Risky area (`money`, `security`, `schema`, `tenant`) | never | yes | yes |
| Built by | this session | this session | `/add-feature` (or the routed command) |
| Before the code | the failing test | a short `design.md`, read by `plan-critic` while the tests are written; the failing tests | that command's own stages |
| Read by | `code-reviewer`, once | the panel and the second reader, once, side by side | that command's own reviewers |
| `run.json` | `task` · `small` | `task` · `medium` | the routed command and its tier |

The paths are for what would go to `/add-feature` or `/fix-bug`. A card routed to `/enhance-ui`, `/refactor` or
`/optimize`, or sent with `--to=`, keeps that command: those keep behaviour and have no failing test to write first.

## 1. The path is set before the build, by a command

The study knows the places. It counts the product lines it expects (tests, documentation and generated files
left out; the nearest card of the same kind is the best measure, `git diff --stat` on it) and asks:

```
python3 .claude/scripts/requirements-check.py --path --files=<every file the plan touches, new ones too> --lines=<n>
path: medium — it reaches money, which is never small · areas: api, money
```

The answer goes into `brief.md`'s header: `path: medium — it reaches money`. The paths are read from file names, so
the study adds what they cannot say: a card that changes a money, permission or customer-data RULE is medium
whatever its files are called. In doubt between two, the heavier. The page of `/task refine` shows each card's
path, and the person changes it with a word: heavier always; lighter only for size, written
`path: medium — 210 lines · lowered to small by <role> <YYYY-MM-DD>`. The check prints that line at the close.

## 2. Small

1. **Red.** Write the test of each requirement line; run it once through
   `.claude/hooks/test-lane.sh record '<cmd>'`. It fails for the reason the card gives. Stage `red`, with that `cmd`.
2. **Build.** Stage `build` first. The least code that makes it pass, as the sibling does it. Commit.
3. **Tests.** The same command through `record` again: green on the committed code. Then once, side by side: the
   card's own checks (§ 7). A screen is opened and its picture kept. Stage `tests`.
4. **Review.** `code-reviewer` alone, briefed with the `run_id`, the brief, the diff and every area in `touches`. It also
   answers for each requirement line: is it built, for every action and kind of record the brief names, does
   its test fail without it, and was anything changed that nobody asked for?
5. Its findings are fixed together, then § 5's reading of the fixes; the green run once more. Close.

## 3. Medium

1. **Design and tests side by side.** `design.md`, one page: the shape, each fact and its one home, who reads it, the
   server's own refusal, the steps. `plan-critic` reads it while the session writes the tests, and runs them red (as above).
   No product code is committed before `plan-critic` has answered.
2. **Build**, by this session, step by step from the task file; the test of the step in hand only. No agent per
   step, no locked contract: the requirement list is the contract, and the second reader holds it.
3. **Tests** once: the card's own checks (§ 7), one command per package, side by side; the walk on the running app, whose address, logins and
   pictures go to the readers of the screen. Note what you broke on purpose and which test caught it.
4. **One round**, in one message: the panel (`card-run-record.md` § 5) and the second reader.
5. All findings fixed in one batch, the tests once, § 5's reading of the fixes, the green run once more. Close.

## 4. A card that turns out bigger rises; nothing starts over

At the end of the build, before the review, ask again with `--path --diff=<base>`. A heavier answer → write it on
the brief's line (`path: small — … · raised to medium <date>: <why>`), set `run.json`'s `tier`, and add only what is missing:

- **small → medium:** `design.md` written from the code as it stands, `plan-critic` reads it, what it finds is
  fixed; then the medium round. With `raised to` on the line the check takes that read after the code, never after the review.
- **medium → large:** `tier: large`, and `architecture-reviewer` joins the round, with the design's split of the work.

A card the study calls large is built by `/add-feature` from the start; the check refuses it here.

## 5. Reading the fixes, until a reading is clean

`card-run-record.md` § 5 holds the rule. In short: one `code-reviewer` reads the fixes; an important finding there is
fixed and read again; the round ends at the first reading with none. The third important finding in the same
place means the design of that piece is wrong: stop patching it.

## 6. The two locks

- **Before:** § 1's command, from the files the card will touch.
- **After:** `requirements-check.py` computes the path again from the real diff. A card that took a lighter one than it
  earned does not close, open its PR or move to review (`card-record-gate.sh`) until what is missing is done.

## 7. What a card runs, who runs it, and the time it is given

MEASURED on the same seven cards: 42 minutes before the code, 67 on it and its tests, 198 after it. The building
session alone ran the type check 18 times a card, a suite 35 times and the linter 15 times, after small edits;
the readers ran most of them again. So a check runs when its answer can change what happens next, and not before.

| minutes (`THR-CARD-TIME`) | before the code | the code | after the code |
|---|---|---|---|
| small | 5 | 15 | 10 |
| medium | 10 | 35 | 15 |
| large | 20 | 60 | 40 |

- **Before the code:** the brief is approved, so nothing is studied twice; open the places it names. The worktree
  is made ready in the background meanwhile. No type check, lint, suite or "before" run: the base is known to be green.
  The one thing that runs is the new failing test.
- **While coding:** the test file of the line in hand, and nothing else. No type check or lint after an edit: they run
  once, when the code is whole, and all they find is fixed together.
- **The card's own checks**, when the code is whole and once more after the batch of fixes; a third run needs a red one
  before it. One command where the project names it (`.claude/testing.json` `card`); otherwise these, side by side:
  the tests that prove the change; the test files it changed and the one beside each file it changed; one type check
  of each package it touched; lint, format and the secrets scan on its own files; the project's rules that read the
  whole tree (a count of files, a list, a ceiling): no name ties one to the file that breaks it, and MEASURED on nine
  cards joined for one test, four had each broken one unseen. After a red run, only what was red runs until it is green.
- **What waits for the one test at the end:** a test that only imports a changed file, any other end-to-end test.
  A batch has it on the joined branch; a card alone has it as one run of the project's
  own selection (`stage2`), after the fixes.
- **The session runs them; a reader reads.** A reviewer starts no suite, type check, lint, build or app: the results
  and pictures are in its brief. It may run ONE test file, when that is what proves a finding. `test-reviewer` alone
  breaks code on purpose: three breaks at most, one command, against the card's own test files.
- **Nobody waits for a command that something else can go beside.** Findings in hand are fixed meanwhile. MEASURED:
  an hour a card was the session sitting on a command of over two minutes with nothing else going on. A command that
  may take over a minute runs in the background; the next step, the report or the PR's text is written while it does.
  It is never started in the foreground and waited out to its time limit, and never polled with `sleep`.
- **The close prints the three times** beside the ones given (`time: before the code … · the code … · after the code …`).
  They go into the report to the person, and a phase marked `OVER` with one line on what it was spent on. The
  time is never a reason to leave out a check, a reading or a fix.
