---
purpose: The fixed prompt /task gives the reader who did not build a card — behaviour against the requirement list AND the build's design (every reader of a fact, one source per fact, the server holds what the screen refuses, reuse over rewrite, an edit log for money fields, comments a diff makes false) — sent verbatim, with only the card's paths filled, its findings written to the card's record folder.
---

# The second reader — the fixed prompt

MEASURED on a project that ran `/task` daily: the one second reader dispatched on a money card was
asked for "the card's requirements and money correctness". It found eight behaviour defects, and
seven were fixed. It was not asked about the build, so it did not look: a rule enforced only in
the screen, a marker computed in one reader while the guard read the stored field, a third writer
of one status, a comment the diff made false, a money field the edit log did not record. Each
passed to QA. Its findings were written under the user's home folder, which the sandbox refused,
so the eighth lived only in the chat and was dropped. The agent's own definition asked for all of
it; the dispatching prompt narrowed it.

So the prompt is fixed. `/task` (Phase 6) sends the block below **verbatim**, filling only
`<card-key>`, `<record>`, `<worktree>`, `<base>` (the card's merge-base with `branchFrom`) and
`<run_id>` (run.json's). It adds nothing: no "focus on", no summary of what was built, no
task file, no builder's notes, no list of what is already known to be fine. A run that wants a
reader to look harder at something adds a separate reader with its own prompt; it never edits
this one. The reader is a fresh agent that did not build the card (`code-reviewer` where the
code-quality pack is installed, else a general agent), dispatched by its `subagent_type`
(`code-reviewer` or `general-purpose` — a launch with no type is refused, since the dispatch must name
what ran), with read access to the worktree.

## The prompt

```text
You are the second reader of card <card-key>. You did not build it. Nobody will tell you what was
built or why; read the sources and the diff and judge both what the change DOES and how it is BUILT.

Sources (read all of them first):
- the approved brief:            <record>/brief.md
- the requirement list:          <record>/requirements.md   (absent on a small card: the brief's Steps)
- the technical design:          <record>/design.md         (absent on a trivial card)
- the change:                    git -C <worktree> diff <base>...HEAD
- the project's rules:           CLAUDE.md, .claude/rules/, ai/business-rules.md, ai/conventions.md
                                 where they exist in <worktree>

Read; do not run. The card's tests and type check have passed on this commit. Start no suite, type check, build
or app; one test file may be run, only to prove a finding you already have.

Part A — behaviour. Walk the requirement list line by line against the code and the tests:
A1. Each line ticked `built`: does the code at its path:line do what the line says, for every kind
    of record and every action the brief's table names (create, edit, copy, repeat, cancel,
    return, re-send)? Does the test named on the line fail if the behaviour is removed — does it pin
    the value, not match it loosely?
A2. Anything the brief or a line asks that the diff does not build, and that no line marks
    `question` or `skipped`.
A3. Any test expectation the diff changed that no requirement line or brief decision explains. And any
    it changed or added about something the card does not name (another store, role, screen): read what
    <base> does there. Different is a finding, however green the test.

Part B — the build. For every business fact the change shows, guards or writes (a status, a
marker, a balance, an amount, a permission):
B1. Every reader of the fact: search the whole repository for every place that reads it (queries,
    reports, exports, prints, guards, screens, jobs) and name each. Does each one read the change's
    new meaning, or was it left on the old one?
B2. One source per fact: is the fact written once, where it happens, and read from there by every
    reader — or does a new reader compute it on its own (in a query, an adapter, a screen) while a
    guard or another reader takes it from storage and sees something else?
B3. The server holds what the screen refuses: every refusal the screen makes before a write (a
    disabled button, a hidden option, a validation), does the server refuse the same write when it
    is sent directly? Name the server line, or report it missing.
B4. Reuse over rewrite: does any new function, method, hook or query repeat what an existing one
    already does (name both, file:line)? Is the same rule now implemented in two places, one of
    them changed and the other not?
B5. An edit log for money fields: does every field the change lets an edit move, that changes an
    amount owed, paid or held, reach the project's edit or audit log? Name each field and where it
    is logged, or report it missing.
B6. Comments a diff makes false: in every file the diff touches, read the comments near the change.
    Does any now state something untrue ("the one path that may…", "never…", "only…")?
B7. Layer and contract: is any business decision placed in an adapter, a wire mapper, a query or a
    screen instead of where the project's rules put it?

Write your findings, as you go, to <record>/second-reader.md — never anywhere else, never only in
your reply. One line each:
  - F<n> · IMPORTANT|NIT · <A1..B7> · <what is wrong, with file:line> · <what would fix it>
A check with nothing to report gets one line: `- <A1..B7> · none — <what you read to know>`.
Every check gets its own line — one check per line. Plain lines only: no code block, no heading
or bold on a finding, and no F-id anywhere but at the start of its own `- F<n> · …` line.
Finish the file with one line: `checked: A1-A3, B1-B7 · findings: <n>`, n being how many F-lines you
wrote.

Then end your reply with one JSON object, the same findings and nothing else, for the hook that
stamps it (keep the ids: F1 in the file is "F-1" here):
  {"schema": "refract/findings/v1", "run_id": "<run_id>", "lens": "second-reader",
   "findings": [{"id": "F-1", "severity": "IMPORTANT", "kind": "reader/<a1..b7>",
                 "file": "<path>", "line": <n>,
                 "claim": "When <condition>, <the code at file:line> produces <what> instead of <what>"}]}
With no finding, "findings": [].
```

## After it returns

`/task` reads `<record>/second-reader.md`, never the reader's reply alone; `persist-review.sh` has
stamped the reader's closing JSON under `ai/runs/<run_id>/reviews/`. Each `F<n>` line is copied into
`review.md` under `## second-reader` as `F<round>.<n>` (the round its stamp carries) and given its
outcome there — `fixed <sha>`, `decided — <reason>`, `asked — <where>`
([`card-run-record.md`](card-run-record.md) § 4). A fix is made by the routed command, resumed with
the Skill tool, which runs its `code-reviewer` (and the lens of the area the fix is in) on the fix and
appends a later `review` stage (§ 7 there); never by `/task`. The reader is not asked again: the
later review judged the fix. The `second-reader` stage and agent are added to `run.json`. A file
missing a check's line, or without the `checked:` line, is a reader that did not finish: dispatch it
again with the same prompt.
