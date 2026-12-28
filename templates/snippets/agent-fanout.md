---
purpose: The rules every command that fans work out to parallel agents follows — how many, where each writes, what stays with the orchestrator, and how a dead agent's work is recovered.
---

# Agent fan-out — the rules for a parallel wave

A wave of agents fails in three ways a single session does not: it burns the usage limit in an
hour, one death loses everything the agent knew, and two agents touching the same shared thing
undo each other. These rules are for every command that dispatches agents in parallel.

## How many

- The command's own cap (`--max-parallel`, default 5) is the ceiling, never the target: no more
  agents than the work has independent units.
- **Near the usage limit, three.** A rate-limit warning in this session, or the person saying the
  limit is close, drops the cap to 3 for the rest of the run. A wave that dies on the limit costs
  more than a slower one that finishes.

## Each agent writes as it goes

- Every agent appends each finding or result to **its own file** the moment it has it —
  `<run dir>/agents/<agent-id>.md` — not in one block at the end. An agent that dies then loses
  the item it was on, not the wave.
- The brief names that file. The orchestrator merges the files after the wave; agents never write
  to a shared ledger directly.
- **When the work serves a card or a spec**, the brief also names the numbered lines of its
  `requirements.md` the agent owns ([`study-before-build.md`](study-before-build.md) § 6 *The
  requirement list*). The agent returns each one `built` (`file:line` + the test that holds it) or as
  a question. A line it does not build, or judges already covered elsewhere, comes back as a
  question, never as a note in its file or a PR body; the orchestrator puts it on the list and says
  it to the person.

## Shared state stays with the orchestrator

Agents read, write code in their own worktree, and run what is theirs alone. They never:

- commit, push, merge or touch a branch other than their own worktree's;
- run the e2e suite or migrations against a shared database;
- regenerate snapshots, ratchet / ceiling files, lockfiles or other generated files many changes
  meet in — those are built once, by the orchestrator, after the wave;
- run a formatter or fixer in write mode on paths outside their own change.

## Builders of one change write; one check runs

Builders that share a change (its slices, side by side) write the code and its tests, then hand over. The orchestrator
runs one joined check when all of them are in: type check, lint, the tests of every slice, the whole-tree rules.

- **One builder, one piece.** Pieces that need nothing of each other are a builder each, side by side, two small ones included.
- **It searches first, then reads by range** the lines it needs, and reads nothing twice.
- **A builder is sent** the card's file, and from it: the rules on its files as `card-file.py ready` printed them, the sibling each new
  file is written like, the home of each rule, and its cases. What it writes meets them as it is written.
- **A builder runs** the unit test file it is writing, by name, and nothing else. No type check, no end-to-end or
  database test, no package suite: it writes those tests and names them in its report as `not run`.
- **One exception:** a slice that writes raw SQL or a migration runs the one test file that proves it, once.
- **It hands over when the code is written.** It never waits for another builder, nor ends its turn on a run in the
  background.
- **A red in the joined check** goes back, all at once, to the builder whose slice it is; the check then repeats only
  what the fix reaches.
- **The round that fixes a review's findings** goes to a new builder, sent the card's file, the findings and the names of the changed files.
  The one who wrote the code has waited for the readers, and its first word then pays for all it ever read again.

Why: four builders on one card had about 15 to 25 minutes of writing each and took 43 to 72. They ran 18 end-to-end runs and 30 type
checks against each other, and the joined check then ran the same tests again. One builder kept from plan to fixes cost 60% of a card's
tokens: it filled its context three times, and a third of what it read it had read before. Two pieces it built in 24 minutes were built
again blind by two builders in 8, for 11% fewer tokens, with two faults not made that the first build's testers had found.

A builder alone, or one in a separate change with its own branch, follows its command's own test step.

## A lane of its own

When an agent must run something heavy, its brief gives it its own lane — a test database name, a
port offset, `isolation: worktree` — and the run goes through `test-lane.sh`, a type check too. Several
test files are one command: ten runners side by side take longer than one with ten files.

**A run is waited for in one call.** The brief of an agent that runs anything says so: a run that ends within ten minutes is one
foreground command with `timeout: 600000`, and one that waits for a file or a line is one loop that ends when it is there. Never a run
in the background with a `sleep` and a look every few minutes: each look sends the agent's whole context again. In a week of this work
3,000 such looks were 5% of all tokens. A longer run belongs to the orchestrator, who is told when it ends.

## Recovering a dead agent's work

On resume (or after a wave where an agent never returned), before re-dispatching:

1. Read every `<run dir>/agents/*.md` — the dead agent's findings so far are there.
2. List the agent worktrees (`git worktree list`) and check each with `git -C <path> status
   --porcelain`. Uncommitted work in one is the dead agent's half-finished change: carry it on,
   or save it as a patch before removing the worktree — never delete it unread.
3. Re-dispatch only what is missing, and say what was recovered.
