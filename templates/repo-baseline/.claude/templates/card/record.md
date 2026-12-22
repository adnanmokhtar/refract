# The record of a change with no card — template

A card's record is copied from its requirement list into its task file (`task-file.py record`). A
change that has no card — a fix found in passing, a change asked in a sentence — keeps a small task
file all the same, on its own branch, with the branch's slug as its key, and writes the three
sections, and what the person settles before production, into it by hand:

    python3 .claude/scripts/task-file.py new <slug> --title="<what changes>" --size=small
    python3 .claude/scripts/task-file.py check <file>
    python3 .claude/scripts/requirements-check.py <file> --change-record

The second check needs all three sections, each a table or `none — <why>`; what a cell, a gap's
state and a count may say is in [`requirements.md`](requirements.md). With `actions` /
`recordKinds` in `.claude/task-flow.json`, the Actions table answers for every one of them.

```markdown
# <slug> — <what changes, in one line>

Card: none
Size: small
State: building
Branch: <branch>
Planned: <YYYY-MM-DD> from <sha>

## Asked
<what was asked, and by whom (a role), in two lines>

## Actions
| Action | <kind of record> | <kind of record> |
|---|---|---|
| change the price | built <path:line> + <the test> | not affected — <why> |

Kinds not touched: <kind> — <why>

Left out: <action>, <action> — <why>

## Gaps
| # | What is left open | Our proposal | State |
|---|---|---|---|
| G1 | <gap> | <proposal> | decided — <the sentence and where it stands> |

## What already exists
| Group | How many | What happens to it |
|---|---|---|
| <open records the rule would change> | <n, counted when and how> | <kept / repaired first / the product owner's call> |

## Before production
| # | What happens | Example | Reaches | Proposal | Answer |
|---|---|---|---|---|---|
| B1 | <what a customer or a user would meet> | <before and after, in numbers> | <n, counted when and how> | <proposal> | open |

## Steps
1. [ ] <action> — check: `<command>` or <what a person sees>
```
