---
description: Review how the work itself went since the last review, then fix it — where the time goes, what goes red or is refused again and again, rules read late, what readers find after the code, tests and rules of no use, slow tools. Use for 'review the workflow', 'راجع الورك فلو', 'why are our cards slow'. Not for reviewing code (/review-changes) or a project's health (/check-health).
compatibility: Reads this machine's Claude Code transcripts, git, and the cards' files. Needs python3 and git; `gh` to open pull requests. Finds nothing on a machine where no session of the project ran.
kind: command
pack: orchestration
version: 1.4.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /review-workflow [--since=<YYYY-MM-DD | days>] [--replay=<card>[,<card>]] [--list]

The person hands over an idea or a card, and the work comes back right the first time: understood whole, simple, fast, secure,
tested, in the least time, whoever typed it and on whatever machine. This command measures how far the last days were from
that, finds why, and **mends the way of working itself**. Typing it is the word to fix: nobody explains it again.

**Five goals, always told together:** right the first time (what readers and testers find after the code), fast (hand-over to
staging or release), cheap (tokens a card), thought through as a specialist would: how often the person had to say what the
work should have seen by itself (a sibling, a better way, a question already answered), and in use: what is installed and
no work opened, and why. Reviews go on for ever: each raises what it can and leaves the rest, by name, to
the next one. Goals raised while another stands still is a good review; one goal raised by quietly lowering another is
not, so what a change costs the others is said with it. No stage and no specialist is taken out to win a goal.

It never touches product code. `--list` stops after § 3 with the list.

## 1. Measure, before any opinion

1. `python3 ~/.claude/scripts/workflow-measure.py --since=<…> --words` (seconds). No `--since`: it goes on from the last row of
   `ai/workflow-reviews.md`. The person's words are read for corrections and kept nowhere. Its shares of time are the main
   sessions' alone: read the agents' waiting and tokens in their own table.
2. The project's own records beside it: the release's log, the test lane's log, the queue's, whatever `CLAUDE.md` names.
3. The tokens of the last cards, specialists and main session apart, counted one way before and after (cache reads at their
   price, a tenth). A record that does not hold them says `not recorded`, never a guess.
4. Read the two slowest cards and the two that came back, from hand-over to end. A number says where; only the session says why.

## 2. Ask each question, with its evidence

| | Look for |
|---|---|
| **Understanding** | a place, role or case the card did not name and a reader or a tester found; a question asked though it was written, or a general rule covered it; an ask done to its letter while its goal, a sibling or older rows were missed; an action done from several places and changed in one |
| **Before the code** | rules opened only after the first edit; a plan that did not say where a rule lives, each case, what it costs to read, who may; what readers found after the code that the plan could have asked |
| **The code** | needless layers, second copies, files and functions near their limit, slow reads, access gaps: the same kind on two cards is a missing guard, not two faults |
| **Checks** | a stop for something small that could be told while writing; a test red in many sessions and never for a real fault; a limit raised by hand every time; a test that repeats another; a check run again on what has not changed |
| **Time** | the dearest step: why this much, what of it is needed; waiting that another order or running side by side removes; a tool with a faster one that catches the same |
| **The machine** | memory, disk, processes left running, a queue that is unfair |
| **Delivery** | how long a release takes and which stage; tries that failed, and for what; a step the test before it already did |
| **What is not used** | the script's own two tables, read first: a specialist that ran and never opened the page of steps it names, a skill the session sees by name alone, a part nothing names. Each gets one end: made to work and tried in a fresh session with plain words, called by its specialist only, or hidden. "Installed" is never told as "working" |
| **The instructions** | two pages that disagree, a page no session opens, a rule that is old, a command that cannot run as written, a setting that is only on one machine. The official docs of each tool the project uses, read again that day: how it wants skills, agents and rules written changes, and a difference is mended in every file of that kind |

A cause is told when it is proved: the session, the line, the run. The rest says `GUESS:`.

## 3. The list

Rank by what it costs over all cards, not by how it looks: minutes × how often, and what reached the person. Leave out what a
review already settled (`ai/workflow-reviews.md` § Settled) unless its number moved.

## 4. Fix, dearest first

- **In the framework first** when another project would meet it, then refreshed here; a project's own fact stays in the project.
- A rule missed twice becomes something that refuses or tells while writing, never one more sentence. Text is replaced, not added.
- A fault's siblings go with it. The simplest thing that ends it wins; a step longer than its use is removed.
- **Only on the person's word:** removing or loosening a test, a permission, a money or a tenant check; spending; anything on a
  server; a release. Ask them together, once, with your recommendation.
- Each change has its own proof and goes through the project's own pull requests and checks.

## 5. Prove it on work already done

Take past cards (`--replay`, else the slowest and the one that came back) and show what the mended way would have caught, and when.
To time a whole card again: a worktree cut from the commit before that card, a fresh session that is given the card and never its
old branch, pull request or file, then the same numbers side by side. Nothing of a replay is merged. A change that shows no gain is taken out, and said.

## 6. Keep one row, then tell them

`ai/workflow-reviews.md`, made the first time: the script's row, then under **Changed** one line for each fix with its pull
request, and under **Settled** what was looked at and left, with why. No names of people or customers.

Tell the person in their language, short: a table first, one line a goal with its number before and now, the same card or
two of one kind; then what was fixed, which goal waits for the next review, and the one thing you need from them. No gain is
told that was not measured, and a goal that got worse is said first.

## Output

```
/review-workflow — since <date>   Status: COMPLETE | NEEDS_INPUT | NOTHING_TO_READ
Work:    <sessions> sessions · <cards> cards
Goals:   right <n → n found after the code> · fast <min → min a card> · cheap <tokens → tokens a card> · thought through <n → n times the person had to point> · in use <used of there → used of there: agents, skills> · next time: <goal>
Before → now: share in tests <% → %> · waiting <% → %> · release <min → min>
Fixed:   <what> (<pull request>)
Left:    <what, why>
Yours:   <one question, or none>
```
