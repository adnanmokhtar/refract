# Card requirements — template

Copy the block only (the fenced `markdown` below), never this page whole: its own heading and fence would end the list's sections and break the check. It goes beside the card's brief (`ops-local/refine/<card>/requirements.md` under `/task`, the run folder of a direct run) when a card comes with a spec or reaches more than one door or role (`.claude/templates/snippets/study-before-build.md` § 6). Fill it before the brief asks for the OK, tick it before the card moves to review; `python3 .claude/scripts/requirements-check.py` reads it by its headings and refuses a card it cannot close. Every section stays; one that truly has nothing says `none — <why>`.

What comes back when it is skipped: a door, role or place the product owner assumed and nobody built; a rule kept on creating a record and lost on editing, copying or returning it, or on another kind of record; and the records that already exist the day the rule ships. Three sections hold those:

- **Actions**: every action the product has on the record against every kind of record. The project names both once in `.claude/task-flow.json`, and the check holds the table to them:

  ```json
  "actions":     ["create", "edit a field", "change the count", "change the price", "copy", "return", "cancel and reopen", "import", "API"],
  "recordKinds": ["own order", "partner's order", "marketplace order"]
  ```

  A cell closes as `R<n>` (the requirement line that holds it), `built <path:line> + <the test>`, or `not affected — <why>`; `gap` or an empty cell keeps the card open. Out of reach: one `Left out: <action>, <action> — <why>` line under the table, one `Kinds not touched: <kind>, <kind> — <why>` line for kinds. A `Named by the card` column (`yes` / `no`) is allowed and is not a kind: it shows the product owner what we covered that the card did not name.
- **Gaps**: what the card leaves unsaid, contradicts or would break, each with our proposal. Settled by the definition, a recorded rule or a precedent → `decided — <that sentence and where it stands>`, never asked. `asked — Q<n>` names its question in `questions.md` beside this file, which the second reader fills (`question-second-reader.md`); what they answer from the files is decided. An asked gap keeps the card open until its row says `answered — <answer> (<role> <date>)`.
- **What already exists** (or `What is already there`, `Existing records`): the live records that break the new rule and the open ones it would compute differently, counted on live data, read-only (§ 4), each with what happens to it.

```markdown
# <card> — requirements

started: <YYYY-MM-DD>

## What it is
<X> is a kind of <Y>, differing only in <Z>.

## Places
Every place <Y> appears, found by a search of the code (the search goes in the middle column), never
from memory: prices, documents and prints, list filters and search, reports and exports, money,
permissions, notifications, the API, every portal.

| Place | Found by | Verdict |
|---|---|---|
| <place> | `<the search, or file:line>` | inherits / differs because <Z> / question |

## Doors and roles
Every way in (each screen, portal, scanner, import, the public API, a webhook) and every role that
meets it, each with what it may and may not do.

## Actions
| Action | <kind of record> | <kind of record> | Named by the card |
|---|---|---|---|
| create | R1 | not affected — <why> | yes |
| copy | built <path:line> + <the test> | R2 | no |

Kinds not touched: <kind> — <why>

Left out: <action>, <action> — <why>

## Gaps
| # | What is left open | Our proposal | State |
|---|---|---|---|
| G1 | <gap, with an example in numbers> | <proposal> | decided — <the sentence and where it stands> |
| G2 | <gap> | <proposal> | asked — Q1 |

## What already exists
| Group | How many | What happens to it |
|---|---|---|
| <open records made before the rule> | <n, counted when and how> | <kept on the old rule / repaired first / the product owner's call> |

## The walk
The day of each person who meets it, end to end, in a few lines each.

## Cases
What a tester tries that the spec does not spell out, each with its expected result: less, more,
added, removed, repeated, returned, for each kind of record and door; save → reopen → the value is
there, edit again → the earlier values hold; the boundary of a number, a unit switched back and
forth; the reporter's own steps for a fix; long text, an empty field, many lines for a print.

## Design elements
Only with a design file (none: take this section out): one row per element (`matches` / `question`;
drop nothing, add nothing),
and the path of a shot of our render beside the file.

## Requirements
One rule × one door per line, its status last:
- R1 · § <spec section> · <requirement> · built <path:line> + <the test that holds it>
- R2 · § <spec section> · <requirement> · question 1 — answered: <answer> (<role> <YYYY-MM-DD>)
- R3 · § <spec section> · <requirement> · skipped — approved by <role> <YYYY-MM-DD>
```

At the close, `python3 .claude/scripts/task-file.py record <task file> --from=<this file>` copies
the Actions, Gaps and What already exists sections into the card's task file, so the record of what
the change does beyond its own words is committed with its code. A change with no card writes
[`record.md`](record.md) instead.
