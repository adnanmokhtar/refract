---
description: "Measures how the work itself went since the last review and mends the way of working: where time goes, what is refused again and again, rules read late, tests and skills of no use. Not code (/review-changes) nor a project's health (/check-health)."
compatibility: Reads this machine's Claude Code transcripts, git, and the cards' files. Needs python3 and git; `gh` to open pull requests. Finds nothing on a machine where no session of the project ran.
kind: command
pack: orchestration
version: 1.6.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /review-workflow [--since=<YYYY-MM-DD | days>] [--parts=<n>] [--replay=<card>[,<card>]] [--list]

Work handed over should come back right the first time, in the least time, on whatever machine. This command measures how
far the last days were from that, finds why, and **mends the way of working itself**. Typing it is the
word to fix.

**Five goals, always told together:** right the first time (what readers and testers find after the code), fast (hand-over to
staging or release), cheap (tokens a card), thought through as a specialist would: how often the person had to say what the
work should have seen by itself (a sibling, a better way, a question already answered), and in use: what is installed and
no work opened, and why. The aim of each is full marks: tell **how far each still is**, never only what changed; a gap seen
stays open, by name, until it closes. What a change costs the other goals is said with it.

**Every piece earns its place** against the same model with no workflow on the same task: right, minutes, tokens. One no better,
or slower than its worth, is mended and measured again; still no better, it goes, named to the person. What protects money,
permissions or data goes only on their word. A small task feels only what it needs.

**It goes round, and never starts over.** Each review takes the next of thirteen parts (§ 2), marks them and stops. One that holds
is not read again until all hold.

Never product code. `--list` stops after § 3 with the list.

## 1. Measure, before any opinion

1. `python3 ~/.claude/scripts/workflow-measure.py --since=<…> --words` (seconds). No `--since`: it goes on from the last row of
   `ai/workflow-reviews.md`. The person's words are read for corrections and kept nowhere. Agents' waiting and tokens
   are in their own table.
2. The project's own records beside it: the release's log, the test lane's log, the queue's, whatever `CLAUDE.md` names.
3. The tokens of the last cards, specialists and main session apart, counted one way before and after (cache reads at a tenth).
   Not on record: `not recorded`.
4. Read the two slowest cards and the two that came back, from hand-over to end. A number says where; only the session says why.

## 2. The parts, in turn

`RC=.claude/scripts/review-cycle.py` (else `~/.claude/scripts/`), on `ai/workflow-reviews.md`:

```
python3 $RC ai/workflow-reviews.md start "<the thirteen names below, with ; between>"   # the first time; later it only adds a new part
python3 $RC ai/workflow-reviews.md next 3                                               # or --parts; what was left open comes first
python3 $RC ai/workflow-reviews.md mark "<part>" holds|open "<the evidence, or what is missing>"
```

**First, whatever the turn: the cards finished since the last review.** The script's table "Stages a card's size owes and its file does
not show" is read whole. A stage that happened on one card and not on its like is a fault of ours: something must make it
happen (a check that refuses, a hook), and its part is marked `open` even if it held.

Each part is judged by the same four: **does it happen every time, does it find what it is there for, its minutes, its tokens.**

| Part | At its best when |
|---|---|
| 1 Understanding | every place, role, kind of record and case the card did not name is found before the code; what is written or follows from a rule is never asked; the goal is served, not the letter |
| 2 Plan and design | the home of each rule, the cases, the cost and the access are said, a specialist read them, and no reader finds later what the plan could have asked |
| 3 Code | rules opened before the first edit; no needless layer or second copy, no function near its limit, no slow read or open door: one kind of fault on two cards is a missing guard |
| 4 Readers | those the change needs, at once, once, inside ten minutes; none left what was theirs to the next stage |
| 5 Checks and tests | what the change reaches and no more; what passed is not run again; red only for a real fault; the small told while writing |
| 6 The tester of a card | sent on every card above a line, by itself, as the code is committed; the app was up; it walked what it said; its minutes held |
| 7 The tester's round | `/tester` finds what a person would come back with. Put three to five past faults back on a branch nobody merges, and count what 6 and 7 find: that number says how good they are |
| 8 Closing and hand-over | the file's check passed before the hand-over; every row a specialist found is fixed or told; the person reads what changed in a minute |
| 9 Staging | from ready to up: minutes, tries that failed and for what, a step the test before it already did |
| 10 Production | the same; who is touched, the way back, and the watch after it were ready before, in the repository |
| 11 Rules and knowledge | the business's rules say what the code does: read ten recent changes against them, both ways; two pages that disagree, a rule that is old, one that is nowhere; the same page reaches every person and machine |
| 12 Commands, agents, skills, hooks | the script's two "not used" tables first: each idle part is made to work and tried in a fresh session with plain words, called by its specialist only, or hidden. Better than the model alone, shown. The official docs of each tool, read that day, and a difference mended in every file of the kind |
| 13 The machine | memory, disk (`finished-copies.py`), what is left running, an unfair queue; each system the team works on; a setting that is on one machine only |

`holds` needs evidence of these days. No card passed through it: replay one (§ 5), or leave it unmarked.

A cause is told when it is proved: the session, the line, the run. The rest says `GUESS:`.

## 3. The list

Rank by what it costs over all cards, not by how it looks: minutes × how often, and what reached the person. Leave out what
`ai/workflow-reviews.md` § Settled holds, unless its number moved.

## 4. Fix, dearest first

- **In the framework first** when another project would meet it, then refreshed here; a project's own fact stays in the project.
- A rule missed twice becomes something that refuses or tells while writing, never one more sentence. Text is replaced, not added.
- A fault's siblings go with it. The simplest thing that ends it wins; a step longer than its use is removed.
- **Only on the person's word:** removing or loosening a test, a permission, a money or a tenant check; spending; anything on a
  server; a release. Ask them together, once, with your recommendation.
- Each change has its own proof and goes through the project's own pull requests and checks.

## 5. Prove it on work already done

Take past cards (`--replay`, else the slowest and the one that came back) and show what the mended way would have caught, and when.
To time a card again: a worktree cut from the commit before that card, a fresh session that is given the card and never its
old branch, pull request or file, then the same numbers side by side. Once a round, run it a third time with no workflow at all. Nothing of a replay is merged. No gain: taken out, and said.

## 6. Keep one row, then tell them

`ai/workflow-reviews.md`: the parts marked (§ 2), the script's row, then under **Changed** one line for each fix with its pull
request, and under **Settled** what was looked at and left, with why. No names of people or customers.

Tell the person in their language, short: a table first, a line a goal: before, now, left to full marks; then what was fixed
and the one thing you need from them. Only measured gains; a goal that got worse comes first.

## Output

```
/review-workflow — since <date>   Status: COMPLETE | NEEDS_INPUT | NOTHING_TO_READ
Work:    <sessions> sessions · <cards> cards · <n> of them through every stage their size owes
Parts:   <the ones looked at: holds | open> · round <n>: <n> of 13 hold · next: <part>
Goals (each with what is left to full marks):   right <n → n found after the code> · fast <min → min a card> · cheap <tokens → tokens a card> · thought through <n → n times the person had to point> · in use <used of there → used of there: agents, skills> · next time: <goal>
Before → now: share in tests <% → %> · waiting <% → %> · release <min → min>
Fixed:   <what> (<pull request>)
Left:    <what, why>
Yours:   <one question, or none>
```
