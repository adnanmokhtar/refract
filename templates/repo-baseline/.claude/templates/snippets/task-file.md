---
purpose: The one file a task on the full path keeps in the project, from its plan to its end, its Before production table (read by every card), and the index and lessons pages generated from all of them.
---

# The task file: plan, checklist, what happened, what we learned

`/task`'s own page (§ 1) gives the shape of an ordinary card's file; from here such a card needs only § *Before
production*. The rest is the shape of a card on `--path=full` or opened before 2026-12-24. One file per task, tracked on
its branch and merged with its code. `python3 .claude/scripts/task-file.py` (`~/.claude/scripts/` where the project has no copy)
writes and checks it.

## Before production

What the person settles before the change reaches a customer: a saved figure that moves, something refused that was
accepted, a door left half-made. Write a note the moment you find it, or `None: <why>`.

```markdown
## Before production
| # | What happens | Example | Reaches | Proposal | Answer |
|---|---|---|---|---|---|
| B1 | <what a customer or a user would meet> | <before and after, in numbers> | <n, counted when and how> | <proposal> | open |
```

`Answer` is one of `open` · `go: <their words> (the <role> <YYYY-MM-DD>)` · `hold: <what is fixed first> (the <role>
<YYYY-MM-DD>)` · `fixed: <the symbol, path or test that does it, in backticks>`. An `open` note does not stop the close: the end
report asks it. It stops the release: `task-file.py check <file> --stage=release` refuses while a note is `open` or `hold:`.

## Where it lives

`.claude/task-flow.json` `"taskFile"`, with `<key>` for the card key; absent → `ai/tasks/<key>.md`. `task-file.py path <key>`
prints it. A project that already keeps one file per card names that file: never a second one.

## The shape

In the repository's language, the title too; product copy is named by its English label or key. No person's name (a role),
no customer data, no secret: `check` refuses an email, a phone number, a key-shaped string, a committer's name, and any
name listed in `.git/info/task-file-names`.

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
<on a full card, the study's inherits table: place | verdict>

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

## Before production                         (above)

## What happened
Done: <YYYY-MM-DD>
For the user: <what changed for the people who use it>
Differs from the plan: <step, what and why> | none
Rules: <the rule> → `<the file it went to>` | none changed: <why>; <n> still true

## Decisions                                  (askPolicy report: end — ask-policy.md § 5)

## What we learned
- asked-though-written: <the question> — answered in `<file>` <§ or line>
- redone: step <n> — <why>
- found-after-done: <what> — <who found it (a role), when>
```

`small` (the brief says `requirements: steps`, or one label, one condition, one screen) needs only `Asked` and `Steps` as its
plan. Any other is `full`: every plan section, an empty one saying `None: <why>`. The step before the last is the card's own
tests; the last is its own proof (the reporter's steps, the result read back).

## The stages

1. **Plan, writing only this file.** After the brief is approved and the branch is cut: `task-file.py new <key> --title …
   --card … [--size small]`, filled from the brief and the study, each place in `Changes` searched again on this commit. A new
   place the definition settles is built and written under `Risks`; one it does not settle is a question.
   `task-file.py plan-commit <file>` commits it and refuses if anything else changed. `brief.md` then keeps its header and a
   `plan:` line.
2. **Build, ticked as it goes.** Build the step, run its check, commit, then `task-file.py tick <file> <n> --proof "<what the
   check showed>"`, committed at once. It refuses while other changes are uncommitted or an earlier step is open. Not done:
   `tick <n> --skipped "<why>"`. Done again: `redo <file> <n> --why "<…>"`.
3. **What happened, before the close.** With a requirement list, first `task-file.py record <file> --from=<record
   folder>/requirements.md`: it copies `Actions`, `Gaps` and `What already exists` in, so they are kept with the code. A
   change with no card writes those three by hand (`.claude/templates/card/record.md`), checked by `requirements-check.py
   <file> --change-record`. Under `askPolicy` `report: end`, `task-file.py report <file> --record=<record folder>` writes and
   prints the end report ([`ask-policy.md`](ask-policy.md) § 5). Then `task-file.py check <file> --stage=close
   --record=<record folder>` names whatever is still open.
4. **What we learned:** one line per lesson, or `None.` A card that comes back gets `State: returned`, new steps numbered
   after the last, and a `found-after-done` line.

## Resume: the file alone says where it stopped

`task-file.py where <file>` prints the last ticked step and the next, after checking that every ticked commit is in this
branch (exit 1 when not). Work after the last tick is the step in hand: run its check, then tick or finish it. Build nothing
twice.

## The index and the lessons page

`task-file.py index` gathers every task file from the working tree and every branch into `_index.md` (one line per task) and
`_lessons.md` (lessons by kind; one whose file another task also named is marked `repeated`). Never typed, never in git.
Refine reads `_lessons.md`, and every file its `asked-though-written` lines name, before it writes a question.
