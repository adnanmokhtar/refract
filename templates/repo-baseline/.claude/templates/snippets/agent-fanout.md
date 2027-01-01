---
purpose: The rules every command that fans work out to parallel agents follows — how many, where each writes, what stays with the orchestrator, and how a dead agent's work is recovered.
---

# Agent fan-out — the rules for a parallel wave

## How many

- The command's cap (`--max-parallel`, default 5) is the ceiling, never the target: no more agents than
  independent units of work.
- **Near the usage limit, three** for the rest of the run: after a rate-limit warning, or when the person
  says the limit is close.

## Each agent writes as it goes

- Each finding or result is appended to the agent's **own file**, `<run dir>/agents/<agent-id>.md`, named
  in its brief, the moment it has it: a death then loses one item, not the wave. The orchestrator merges
  the files; agents never write to a shared ledger.
- **When the work serves a card or a spec**, the brief also names the numbered lines of its
  `requirements.md` the agent owns ([`study-before-build.md`](study-before-build.md) § 6 *The
  requirement list*). Each comes back `built` (`file:line` + the test that holds it) or as a question. A
  line it does not build, or judges already covered, is a question, never a note in its file or a PR
  body; the orchestrator puts it on the list and says it to the person.

## Shared state stays with the orchestrator

Agents read, write code in their own worktree, and run what is theirs alone. They never:

- commit, push, merge or touch a branch other than their own worktree's;
- run the e2e suite or migrations against a shared database;
- regenerate snapshots, ratchet or ceiling files, lockfiles or other generated files many changes meet
  in: the orchestrator builds those once, after the wave;
- run a formatter or fixer in write mode on paths outside their own change.

## Builders of one change write; one check runs

Builders that share a change write the code and its tests, then hand over. When all are in, the orchestrator runs one
joined check: type check, lint, the tests of every slice, the whole-tree rules.

- **Send `implementer`**, and `general-purpose` only where it is not installed: that one starts with every tool and every skill's
  line, and carries them in each of its steps. A card's piece has no locked test to judge it, so give it the `model` you run on.
- **One builder, one piece,** small enough to end within about 60 steps: each step sends again all it has read. Pieces that need nothing of each other are a builder each, side by side, two small ones included.
- **It searches first, then reads by range**, asks for all it needs next in one message, and reads nothing twice.
- **A builder is sent** the card's file, and from it: the rules on its files as `card-file.py ready` printed them, the sibling each new
  file is written like, the home of each rule, and its cases.
- **A builder runs** the unit test file it is writing, by name, and nothing else: no type check, no end-to-end or
  database test, no package suite. It writes those tests and names them in its report as `not run`.
- **One exception:** a slice that writes raw SQL or a migration runs the one test file that proves it, once.
- **It hands over when the code is written.** It never waits for another builder, nor ends its turn on a run in the
  background.
- **A red in the joined check** goes back, all at once, to the builder whose slice it is; the check then repeats only
  what the fix reaches.
- **The round that fixes a review's findings** goes to a new builder, sent the card's file, the findings and the names of the changed files:
  the one who wrote the code would pay again for all it ever read.

Why: four builders each checking alone took 43 to 72 minutes for 15 to 25 minutes of writing. One builder kept from plan
to fixes cost 60% of a card's tokens.

A builder alone, or one in a separate change with its own branch, follows its command's own test step.

## A lane of its own

An agent that must run something heavy gets its own lane in its brief (a test database name, a port
offset, `isolation: worktree`), and the run goes through `test-lane.sh`, a type check too. Several test
files are one command: ten runners side by side take longer than one with ten files.

**A run is never looked at while it goes:** each look sends the whole context again (one builder looked 119 times in a day). One that
ends within ten minutes is one foreground command with `timeout: 600000`. A longer one, or one that may queue: `run_in_background`, then
end the turn with one line and no report; its end wakes the agent, and the caller sees that it waits. Both are on the builder's page.

## Recovering a dead agent's work

Before re-dispatching:

1. Read every `<run dir>/agents/*.md`.
2. List the agent worktrees (`git worktree list`) and check each with `git -C <path> status
   --porcelain`. Uncommitted work in one is the dead agent's half-finished change: carry it on,
   or save it as a patch before removing the worktree — never delete it unread.
3. Re-dispatch only what is missing, and say what was recovered.
