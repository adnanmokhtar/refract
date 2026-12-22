---
purpose: The one file a task keeps in the project, from its plan to its end — the plan written before any code, the steps ticked as they are done, what happened, and what we learned — and the index and lessons page generated from all of them.
---

# The task file — plan, checklist, what happened, what we learned

Each task has ONE file in the project, tracked in git on the task's branch and merged with its code.
It is the approved brief grown into a plan (`study-before-build.md` § 6): it replaces the committed
`brief.md`, `design.md`, `acceptance.md` and the typed `_index.md` line of the record folder (§ 9),
and the `result.md` of a card built in its own session. `study.md`, `questions.md` and `requirements.md` stay the
working files beside the brief (`ops-local/refine/<card-key>/`, shared on `task-briefs`).

`python3 .claude/scripts/task-file.py` (`~/.claude/scripts/` where the project has no copy) writes
and checks it. Python and git only, so it runs on Windows too.

## Where it lives

`.claude/task-flow.json` `"taskFile"` names it, with `<key>` for the card key; absent →
`ai/tasks/<key>.md`. A project that already keeps one file per card names that file
(`"taskFile": "ai/cards/<key>.md"`), and the plan joins it: one task, one file, never a second
folder. `task-file.py path <key>` prints it.

## The shape

Written wholly in the repository's language, the title too: a card titled in another language is
translated, and product copy (a label, a column header) is named by its English label or its key,
as the repository's own docs name it. Header lines, one per line, above the first section:

```markdown
# <key> — <title>

Card: <link>
Size: small | full
State: planned | building | parked | done | returned
Branch: <branch>
Planned: <YYYY-MM-DD> from <sha the plan was read on>
Approved: <role> <YYYY-MM-DD> (<what the approval covered: the brief, new copy, a migration>)

## Asked
<what is asked, in two lines>

## What it is
<X> is a kind of <Y>, differing only in <Z>.
<on a full card, the study's inherits table under it: place | verdict>

## Questions
| # | Question | Answer | By | On |
|---|---|---|---|---|
| Q1 | <question> | <answer> | the product owner | <YYYY-MM-DD> |

## Changes
| Where | Found by | What changes |
|---|---|---|
| `<path>` | `<the search that found it>` | <the change> |       (a pipe inside a cell: `\|`)

## Not changing
- <what stays as it is>

## Risks
- <what could break, and what holds it>

## Steps
1. [ ] <action> — check: `<command>` or <what a person sees>
2. [x] <action> — check: `<command>` — done <YYYY-MM-DD HH:MM> · <sha> · <what the check showed>
3. [-] <action> — check: <…> — skipped <YYYY-MM-DD HH:MM> · <why>

## Before production
| # | What happens | Example | Reaches | Proposal | Answer |
|---|---|---|---|---|---|
| B1 | <what a customer or a user would meet> | <before and after, in numbers> | <n, counted when and how> | <proposal> | open |

## What happened
Done: <YYYY-MM-DD>
For the user: <what changed for the people who use it>
Differs from the plan: <step, what and why> | none
Rules: <the rule> → `<the file it went to>` | none

## Decisions                                  (askPolicy report: end — ask-policy.md § 5)
| # | Decision | Kind | Why | Where | Verdict |
|---|---|---|---|---|---|
| D1 | <what the run chose> | technical, business or finding | <the rule or sibling that settled it> | `<path:line>` | awaiting |

## What we learned
- asked-though-written: <the question> — answered in `<file>` <§ or line>
- redone: step <n> — <why>
- found-after-done: <what> — <who found it (a role), when>
```

- **Size.** `small` when the brief says `requirements: steps`, or the card is one label, one
  condition, one screen: `Asked` and `Steps` are its plan, five lines are enough. Anything else
  is `full`: every plan section, a section with nothing saying `None: <why>`.
- **Questions** carry every question the brief asked, with its answer, who gave it and the date.
  `By` is a role (the owner, the product owner, the tester, a developer), never a name.
- **Changes**: every place, each found by a search named in `Found by` (`study-before-build.md`
  § 2b–3), never from memory.
- **Steps**: in order, each with the check that proves it. The card's own checks at its test
  level (`/task` § *Words after the ref*) are the step before the last; the last step is the
  card's own proof (the reporter's steps, the e2e that reads the result back).
- **Before production**: what the person settles before the change reaches a customer — a saved
  figure that moves, something refused that was accepted, a door left half-made — one note each, or
  `None: <why>`. Written the moment it is found, by whoever finds it. Answers: `open` · `go: <their
  words> (the <role> <YYYY-MM-DD>)` · `hold: <what is fixed first> (the <role> <YYYY-MM-DD>)` · `fixed: <the
  symbol, path or test that does it, in backticks>`. A file planned from 2026-12-23 on carries it, and
  one that has it is held to it whatever its day. `record` leaves it as it stands.
- **No person's name, no customer data, no secret.** `check` refuses an email, a phone number,
  a key-shaped string, and every name that has committed to the repository; a machine may add
  more names in `.git/info/task-file-names` (one per line, never committed).

## The stages

1. **Plan — it reads, and writes only this file.** After the brief is approved with no open
   question, and after the card's branch is cut: `task-file.py new <key> --title … --card …
   [--size small]` writes the skeleton (with `Planned: … from <HEAD>`); the plan is filled from
   the brief, its answers and the study, and each place in `Changes` is searched again on this
   commit (the searches in `Changes`, not the study's other reads). A place that search finds and
   the brief did not name is built when the definition settles it (`study-before-build.md` § 2b),
   written under `Risks` and told to the person; one it does not settle is a question, and the
   card goes back to its brief. The project's own rules that read the file's folder (a language
   rule, a words check) run on it first. `task-file.py plan-commit <file>` commits the plan, and refuses
   when anything else in the worktree changed or a commit since `from` touched another path: the
   read-only stage held by a check, not a sentence. After the commit, `brief.md` keeps only its
   header (status, approvals, `posted:`, branch, PRs, run) and a `plan:` line naming the file, and
   is pushed; the person reads the plan printed in the chat, and the file. The test level is set
   at the build, not here.
2. **Build — ticked as it goes.** Each step: build it, run its check, commit its code, then
   `task-file.py tick <file> <n> --proof "<what the check showed>"`. The tick names the step's
   commit (HEAD; `--commit <sha>` for another), the time, and the proof, and is committed at once
   on the card's branch, so a closed session or a power cut loses at most the step in hand. It
   refuses while the worktree holds changes outside this file (the step is not committed yet) or
   an earlier step is open. A step not done: `tick <n> --skipped "<why>"`. A step done again:
   `task-file.py redo <file> <n> --why "<…>"` reopens it and writes its `redone` lesson.
3. **What happened — at the end.** Filled before the closure check; `task-file.py check <file>
   --stage close` refuses a step still open, a `Done:` date missing, or a `Rules:` line naming a
   file that is not in the tree, or a `Before production` that is missing, or holds a note with no
   number in its example, no count, no proposal or no known answer. An `open` note closes: the end
   report asks it, and it stops the release instead. The project's production release runs
   `task-file.py check <file> --stage=release` on every task file it carries: that reads the notes
   alone, and refuses while one is `open` or `hold:`. A card with a requirement list first gets its record:
   `task-file.py record <file> --from=<record folder>/requirements.md` copies the list's `Actions`,
   `Gaps` and `What already exists` in before `Steps` (replacing an earlier copy) and commits the
   file, so what the change does beyond its own words (every action, every kind of record, what
   the card left open, the live records it meets) is in the project with the code, not only in the
   working folder. The close reads the record folder and refuses a file without a section its list
   holds. It also refuses a `fixLists` card whose brief has no `returned:` line, and a card that came back with a
   pull request opened before that and not finished (`pr:` says which), until `pr text:` says its title and body were read against what is built now. The copy carries the list's `started:` as `Started:` (`undated` for a list with none, which is an
   old list), and `requirements-check.py
   <file> --change-record` checks it by the rules of that date; a list with none of the three
   sections records nothing, and there is no copy to check. A change with no
   card writes the same three sections into its small task file by hand
   (`.claude/templates/card/record.md`).
   **Decisions and parked questions** follow [`ask-policy.md`](ask-policy.md): a question met
   mid-build under `midRun: park` is a `Questions` row answered `parked — <what waits>` by `the
   run`, and the steps it holds are ticked `--skipped "parked on Q<n> — <what waits>"` while the
   rest are built. Under `report: end`, `task-file.py report <file> --record=<record folder>` writes
   the one end report (the `Decisions` list, the parked questions, then the notes that wait before production) to the record folder and
   prints it for the person, and the close (`--record` too) refuses a decision left off the list.
4. **What we learned** — one line per lesson, of the three kinds above, or `None.` A
   `found-after-done` line is added when the card comes back (`State: returned`, new steps
   numbered after the last).

## Resume — the file alone says where it stopped

`task-file.py where <file>` prints one line — `455: step 2 of 4 done (8c1e2f0, 2026-12-19 14:02);
next: step 3 — <action>` — after checking the file against the code: every ticked commit is in
this branch (exit 1 when one is not), and any commit after the last tick, or any uncommitted
change, is printed as the step in hand. That work is run against its step's check, then ticked or
finished; nothing is built twice.

## The index and the lessons page

`task-file.py index` gathers every task file from the working tree and from every local and
remote branch (the newest version of each wins, so a card in flight shows its state), and writes
two pages beside them, never typed:

- `_index.md` — one line per task: key, title, planned date, state, what changed for the user,
  its lessons;
- `_lessons.md` — every lesson grouped by kind; a lesson whose file was named by another task
  too is marked `repeated`, so a source questions keep missing is seen.

Both are kept out of git through the repository's local exclude file: every card's branch would
otherwise edit the same two files, and any two cards would conflict on them. They are rebuilt at
the start of `/task refine`, of a drain, and of any run that writes a question; refine reads
`_lessons.md` before it writes one, and reads first every file its `asked-though-written` lines
name.
