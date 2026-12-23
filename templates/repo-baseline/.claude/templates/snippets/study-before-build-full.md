---
purpose: What the full path of /task adds to the study. Read only on --path=full, or for a card opened before 2026-12-24.
---

# Study before build: the full path's record folder and second reader

## 0. The record folder

`ops-local/refine/<card-key>/` is local and ignored by git. The project's `task-briefs` branch is the shared record: `task-briefs.py pull` before you
read a brief, `task-briefs.py push <card-key>` after every write. `brief.md` starts with this header:

```
card · origin: <list> · status: awaiting answers | awaiting approval | approved | parked at <gate|question|decision> | replaced by <key>
requirements: list | steps          (list = a requirements.md beside it)
approved by <role> <date> (said OK | answers added no work) · gates: <H1/H2 approved by role, date>
second read: <YYYY-MM-DD> · <n> findings, every one closed
returned: <YYYY-MM-DD> · <what the tester's record shows>       (a card from a `fixLists` list; else `no — <why>`)
posted: <id of every comment /task posted on the card>
card-id: <the tracker's id for the card> · <its short link / key>
branch: <the card's branch> · pr: <each PR link> (<target>, opened <YYYY-MM-DD> | merged | closed)
pr text: <YYYY-MM-DD> · <read against what is built now>        (a returned card whose PR was opened before it came back)
session: <the card's session id>        (a card built in a session of its own)
run: <run-id> · worktree: <path>        (only while a build is in progress or parked)
```

- **status:** under `askPolicy` `plan: no` a brief with no open question is `approved`, never `awaiting approval`
  (`task-file.py policy` prints the policy). `replaced by <key>` from the moment that is known: not studied, asked or
  built again, and named to the person so they can close it.
- **origin** is the pick list the card came from, never `waitIn`. None written: the card's list if it is a pick list, else
  the first `pickFrom` list.
- **`brief.md` missing after the pull:** a card with Plan comments ending `— /task` is rebuilt from them once and pushed
  (the latest Plan comment is the brief, Answer comments its answers, a ✓ the approval, a Gate comment a gate, a park
  comment's cards go in under their keys); its questions are not posted again. Any other card has no brief yet.
- **Only `study.md` missing:** run the study again alone. Ask nothing new unless it finds what the brief did not cover.
- After approval the brief grows into the card's task file ([`task-file.md`](task-file.md)): `Problem` and `We will` become
  `Asked`, `Where` becomes `Changes`, `Existing` and `Gaps` become `Risks` or answered `Questions`. `brief.md` keeps its
  header.
- Only the questions, the answers and the test steps go on the card. The brief is shown to the person in the chat.

## 6. The brief's second reader

Before the brief is shown, approved or pushed as ready, one reader who did not write it reads the card, its files, the
brief and the code it names. It answers:
1. What would the product owner expect from this card that the brief does not cover? Each gap becomes a row of the § 2b
   table, a decision, or a candidate question that goes through both stages. An empty `Actions` cell is a gap, and so is
   an action the product has and the table does not name; so is a spec line with no requirement line.
2. Does the source of each conflict, decision and count exist, and say what the brief says? A product owner's answer
   dated after a file is the newer word, not a conflict.

A screen's look is also signed by a design reviewer who did not build it: fields on the project's grid with no hole
mid-row and none alone across a desktop row, related fields together, labels, heights and spacing like the sibling
screens, the primary action obvious, every state drawn (empty, loading, error, long text).

Close each finding in the line it is about, with its evidence; what the line said before goes to `study.md`. Write the
header's `second read:` line. Then, before the brief is shown or pushed:
- `python3 .claude/scripts/task-file.py brief <folder>` passes (the status, the second read, and no person's name, email,
  phone number or key in the card's files);
- the list's shape passes: the project's `studyCheck`, else `requirements-check.py <folder>/requirements.md --study`.

A batch gets one reader of the questions for all its cards, and one reader of the briefs for every six cards.
