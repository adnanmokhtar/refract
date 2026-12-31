---
purpose: The study every build or spec command runs before it writes code or a card. What exists today, where else the change applies, what it conflicts with, the questions in one list, and a plain brief the person approves.
---

# Study before build: understand it fully, ask once, then build

You understand a task when you can say, in the person's own words, what changes, where, for whom, and what stays the
same. A gap is settled from what is written, or it becomes a question asked before any code, in one batch. It is never
filled by a guess. What is asked and what waits for an OK is the project's `askPolicy` ([`ask-policy.md`](ask-policy.md)).
A one-line change gets a one-paragraph study.

## 0. Where the files go
- **A direct run** (`/add-feature`, `/fix-bug`): `ai/runs/<run-id>/brief.md` and `study.md`, `questions.md` when there
  are questions, `requirements.md` when § 6 asks for one. Kept with the code by § 9.
- **Under `/task`:** the card's one file (`/task` § 1). Only `--path=full`, or a card opened before 2026-12-24, keeps a
  record folder, `ops-local/refine/<card-key>/`: its header and sharing are in
  [`study-before-build-full.md`](study-before-build-full.md) § 0. Before the first write there:
  `git check-ignore -q ops-local/ || echo 'ops-local/' >> .gitignore`.

## 1. Read the business as it is today
- `ai/business-rules.md` for the areas touched, `ai/business-flows.md` for the flow, `ai/core/glossary.md` for the
  words. No section for an area: read its rules from the code and note them in `study.md`.
- A rule written there is the business's decision. It outranks what a typical product of this kind would do.
- A behaviour the code enforces that no recorded rule covers may be deliberate or may be the bug: ask "intended?".

## 2. Find what exists
For each noun in the task: the screens, routes and jobs that show it or act on it; the guard, condition or default the
code applies today; and **a precedent** (a sister integration, the same filter on another list). The task follows the
precedent: write "done like <precedent>" instead of asking. Also read now, not later:
- the task's attachments and linked specs, whole;
- the tests and ADRs that assert something the task would change;
- who decided the line the task changes (`git log -S`, the commit, its card). A person's decision changes only by the
  card's own words or an answer;
- the card's branches and PRs, from git (`git merge-base --is-ancestor`), never from a note. Finished work that is not in
  the branch the tester uses is the brief's first line;
- **on a card the tester sent back:** the data and the logs of the tester's own record, read-only, before you write the
  cause. "Cause unknown" stands only beside what was read.

## 2b. What it is in the business: read the task as its product owner would
1. **Name it in one sentence: "X is a kind of Y, differing only in Z."**
2. **A kind of Y inherits everything Y does.** Search the code for every place Y appears: prices, documents and
   prints, list filters and search, reports and exports, money, permissions, notifications, the API, every portal. One
   table row per place: `inherits` / `differs because <Z>` / `question`. This is the task, not added scope.
3. **Every action, not its birth alone:** create, edit (each field, the count, the price), copy, return, cancel and
   reopen, import, an outside system sending it again, for each kind of record the rule meets. A rule built for creating
   and lost on editing is half built.
4. **Walk it as each person who meets it,** to the accountant at month end. Fix in the plan what would
   look wrong to them.
5. **Decide like the product owner** what the definition, today's rules or a precedent settle. Ask only what someone
   who knows this business would still ask.

A card that asks for an explanation, a review or a list gets that and stops there: the repair is the person's next word.

## 3. Scope: every place the change applies
Places § 2b marks `inherits` are in scope: other portals, roles, lists, exports, prints, the API, the mobile app. A place
neither the task nor the definition settles becomes one question with the list ("also in A, B, C?").

**Reach is what belongs to the thing being worked on.** A place is in scope when the change is that person's business
there, not because it shows the same record or shares the code: a warehouse added to the order is not added to the page of
someone who has nothing to do with warehouses. Shared code changes for its own person only; a test shows the others the same.

**A bug is searched twice:** the buggy expression across the code, and every place that shows or counts the same thing,
checked for the same wrong behaviour. All are one bug and are fixed together. A place that serves another kind of
customer or record first passes [`refute-before-report.md`](refute-before-report.md) § 0. A different fix is a question.

## 4. What already exists: counted, not guessed
A rule that holds for new records meets the old ones the day it ships. Count on live data, read-only, the way the
project allows: how many rows break the rule; how many open records would compute differently, and by how much; what
an old record gets the first time the new action is pressed on it, with an example; and what happens to each group
(repaired, kept on the old rule, changed) and who said so. The query goes in `study.md`. May not read live data: hand the
query over. A rule about money, access or what is accepted is not approved without the count.

## 5. Conflicts, and gaps in the card itself
- **The task states the new rule:** build it, and list the change ("today X; after this, Y") with the tests and ADRs
  that pinned the old one. Never silently.
- **An exception the card grants to one case stays with that case.** Taking it to siblings a recorded rule covers is a
  new rule of ours: name it, do not build it.
- **Ask first only when** the change can harm something outside the task (booked money, access, data lost, an outside
  system), or two readings give two outcomes and nothing written settles it.
- **Gaps:** what the card leaves unsaid, contradicts or would break. Each has our proposal and is *decided*, with the
  source that decides it, or a candidate question.

## 6. The questions and the brief

**Questions, in two stages.** *Stage one, the writer:* read every source whole first (the card, comments, files,
earlier answers on sibling cards, the rules, what the product does today), then `what-is-written.py` on each candidate. One becomes a
question only when every line below can be written for it in `questions.md`; "as today" is refused, write it out:

```
writer: <who wrote the questions>

## Q1 · <the question>
- today: <what the product does now, step by step>
- example: <a case with names and numbers>
- options: a) <choice, and what it changes> (recommended) b) <choice, and what it changes>
- searched: <sources> · <words>
- nearest: "<quote>" — <file § or comment date>
- not enough because: <one line>
- second reader: answered | leans | smaller | open — <quote and place, or why> (<who>)
- third reader: <the same, only for what the second left `smaller` or `open`> (<who>)
```

*Stage two, a reader who did not write them:* a fresh agent gets the sources, the bare questions and the prompt in
[`question-second-reader.md`](question-second-reader.md), never the brief. Copy its verdict as given: `answered` makes it
a decision, but only when the quote answers this very question; `leans` is built that way and told in one line, unless it cannot
be undone or moves live money; `smaller` leaves the uncovered part. What is left `smaller` or `open` goes, all at once, to a **third** reader with the same prompt and
nothing of the second's; its verdict holds, and only what it leaves too goes out.
`python3 .claude/scripts/questions-check.py <folder>` (`--required` when the brief has questions) exits 0 before a
question is shown or posted. Dropped ones reach the person under "Answered from the files", one line each.

**The brief**, in the person's language, no code terms. A small task keeps the first two lines and `Questions`:

```
<task title>
Problem:      <what is wrong or missing today>
We will:      <one or two lines>
Steps:        1. … 2. …
Not changing: <what stays as it is>
Existing:     <n rows break it, n open records change, what happens to each>
Gaps:         <gap: our proposal: decided by <source> | Q<n>>
Where:        <the screens, portals and roles it reaches>
To approve:   <every new or changed string in each language · every migration by name · every saved figure that will differ>
Test it:      <how a person checks it>
Questions:    1. … (options)        (none → "none")
```

For `To approve`, walk every state each screen can end in (done, partly, refused, too many, empty, working) and write its
sentence now. A task that changes a screen shows the look first, beside its sibling screen.

**A second reader for the brief** checks what the product owner would expect and the brief lacks, and every claim and
count against its source. On a direct run above trivial that is `@plan-critic`; the full path's form is in
[`study-before-build-full.md`](study-before-build-full.md) § 6. A finding rewrites the line it is about.

**The requirement list.** A card with a spec, or that reaches more than one door or role, also gets `requirements.md`:
copy the fenced block of `.claude/templates/card/requirements.md`, which explains each section, and keep every section.
One rule × one door per line, each closing as `built <path:line> + <test>`, `question <n> — answered: …` or
`skipped — approved by <role> <date>`. A `none — <why>` Actions table still needs the `Left out:` line naming every action.
A gap still `asked — Q<n>` keeps the card open until its answer is written on the row. `requirements-check.py <file>
--study` checks its shape before the build, and `requirements-check.py` closes it.

**An improvement task** (performance, refactor, scale, database, a new technology) carries its decision card after `We
will` ([`decide-before-change.md`](decide-before-change.md) § 8).

## 7. Answers and approval
- **Approval is the person's OK on the brief as it stands.** Under `plan: no` a brief with no open question is
  `approved by the run (askPolicy: plan=no) <date>`. Under `plan: approve` an answer counts as approval only when it adds
  no scope, place or step (recorded `answers added no work`, never as an OK); else show the revised brief and wait.
- Under `/task` the OK and every gate come from the person in the chat, never from a card comment.
- Each answer goes into the brief with who gave it and when. Only a person changing what is asked makes a brief stale.
- `--yes` skips the wait only when there are no questions. `/fix-bug --fast`, typed by the person, prints a one-line brief.
  `--plan` embeds the brief, its answers and the study in the plan file. No brief at all: only a change with no runtime effect.

## 8. Business rules: keep them current
A task that adds, changes or removes a rule updates **both** files in the build's commit, or it is unfinished:
- `ai/business-rules.md`: edit the rule in place, with where it is enforced (`file:line`);
- `ai/business-rules-history.md`, append only: `<date> · added|changed|removed · <area> · <rule before> → <rule after> ·
  why · <card> · <branch>`. A rule read from the code for an uncovered area: `added · … · (recorded from code)`.

## 9. Keep the record in the project
A direct run commits `ai/features/<YYYY-MM-DD>-<slug>/` with the code, in the repository's language: `brief.md` (with
answers and who gave them), `questions.md`, `study.md`, `requirements.md` when there is one, `design.md` (how it was built
and why this shape; for a bug, the cause and the fix) and `acceptance.md`. Then one line in `ai/features/_index.md`:
`<date> · <title> · <card> · <branch> · ai/features/<YYYY-MM-DD>-<slug>/`. Under `/task` the record is the card's file
([`task-file.md`](task-file.md)).

## 10. Study once: the design starts from it
`study.md` is notes with paths: what each file read showed, the rules, the precedent, the places, the counts, the
conflicts. `@product-analyst` and `@architect` start from it and read only what it does not cover.
