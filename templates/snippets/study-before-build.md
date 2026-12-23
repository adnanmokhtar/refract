---
purpose: The study every build or spec command runs before it writes code or a card — what exists today, where else the change applies, what it conflicts with, the questions in one list, and a plain brief the person approves.
---

# Study before build — understand it fully, then ask once, then build

A task is understood when you can say, in the person's own words, what changes, where, for whom,
and what stays the same. **No assumption fills a gap.** A gap becomes a question, asked before any
code, together with every other question about the task. Nothing is built while a question is
open. A question that appears only during the build stops the piece of work it changes and goes
back to the person; it is never answered by a guess, and the pieces it does not change are built.
A card that reaches QA with an open question was not ready to build. Which points are asked at
all, whether the brief waits for an OK, and what a mid-build question does are the project's
`askPolicy` ([`ask-policy.md`](ask-policy.md)).

Used by:
- `/task`: § *Refine mode* and every single-card run;
- `/add-feature`: P0 step 6;
- `/fix-bug`: Phase 1;
- `/analyze-task` and `/expand-task`;
- a user story, whoever asks for it ([`user-story.md`](user-story.md)).

## 0. Where the files go
- **Under `/task`:** `ops-local/refine/<card-key>/brief.md` and `study.md`, `questions.md` when
  there are questions, and `requirements.md` when the card has one (§ 6). The brief starts with a header:

  ```
  card · origin: <list> · status: awaiting answers | awaiting approval | approved | parked at <gate|question|decision> | replaced by <key>
  requirements: list | steps          (list = a requirements.md beside it, § 6)
  path: small | medium | large — <why>   (`requirements-check.py --path`, card-paths.md § 1)
  approved by <role> <date> (said OK | answers added no work) · gates: <H1/H2 approved by role, date>
  second read: <YYYY-MM-DD> · <n> findings, every one closed      (the brief's second reader, § 6)
  returned: <YYYY-MM-DD> · <what the tester's record shows>       (a card from a `fixLists` list, § 2; else `no — <why>`)
  posted: <id of every comment /task posted on the card>
  card-id: <the tracker's id for the card> · <its short link / key>   (what a move to review names)
  branch: <the card's branch> · pr: <each PR link> (<target>, opened <YYYY-MM-DD> | merged | closed)   (once cut / opened)
  pr text: <YYYY-MM-DD> · <read against what is built now>        (a returned card whose PR was opened before it came back)
  session: <the card's session id>        (a card built in a session of its own, once opened)
  run: <run-id> · worktree: <path>        (only while a build is in progress or parked)
  ```

  **The status follows the project's `askPolicy`** (`task-file.py policy`), read before it is
  written: under `plan: no` a brief with no open question is `approved`, never `awaiting approval`
  (§ 7). **A card another card replaces** is `replaced by <key>` from the moment that is known (a
  comment, the new card's text, an answer): it is not studied, asked or built again, and the page
  names it so the person can close it.

  The origin list is the pick list the card was in when `/task` took it. It is never `waitIn`: a
  card taken from `waitIn` keeps the origin it had. When the card carries none (filed by
  `/analyze-task` or `/expand-task`), the origin is the card's current list if that is
  a pick list, else the first `pickFrom` list.

  Before the first write, run:

  ```
  git check-ignore -q ops-local/ || echo 'ops-local/' >> .gitignore
  ```

  This folder is local and gitignored, so the shared checkout stays clean. The card carries only
  the questions, the answers and the test steps (`/task` § *Board comments*), so the plan is shared
  through git instead: **the project's `task-briefs` branch is the record; this folder is its
  working copy.** `/task` runs `task-briefs.py pull` before it reads a brief and
  `task-briefs.py push <card-key>` after every write to one, so another machine or a teammate reads
  the same brief, answers, approval, gates and decision-card picks. When `brief.md` is still
  missing after the pull:
  - **a card briefed before this rule** carries a Plan comment ending with the line `— /task`.
    Rebuild `brief.md` from those comments once, and push it: the latest Plan comment is the brief
    and its first line names the origin list; the Answer comments are its answers; a ✓ comment is
    the approval; a Gate comment is a gate approval; a park comment's decision cards go in under
    their keys, and an Answer comment naming a card's key is its pick (`decide-before-change.md`
    § 8). Its questions are not posted again;
  - **any other card** has no brief yet.

  When only `study.md` is missing, the study is re-run alone, asking nothing new unless it finds
  something the approved brief did not cover.
- **A direct run** (`/add-feature`, `/fix-bug`): `ai/runs/<run-id>/brief.md` and `study.md`, and
  `requirements.md` when the run has one (§ 6). The command opens its run before the study.
- **The record, committed with the code.** Under `/task`: the card's task file
  ([`task-file.md`](task-file.md)), the approved brief grown into a plan, its steps ticked as they
  are built; the files above stay the working copy, and `record=` names their folder. A direct run:
  `ai/features/<YYYY-MM-DD>-<slug>/` (§ 9), copied from its run folder; the command that builds
  writes `design.md` and `acceptance.md`.

## 1. Read the business as it is today
- **`ai/business-rules.md`**: the current rules of the areas the task touches. When the file has no
  section for an area, read that area's rules from the code (§ 2) and note them in `study.md`.
  They are written into the rules files only in the build's commit (§ 8), never while studying.
- **`ai/business-flows.md`** for the flow, and `ai/core/glossary.md` for the words.
- **A rule written there is the business's decision.** It outranks a general idea of how this
  kind of business works. Never replace it with "what a typical ERP or store would do".
- **Only a recorded rule is a decision.** A behaviour the code enforces that no recorded rule
  covers may be deliberate or may be the bug. When a guard, a condition or a default looks
  deliberate, ask "intended?" in the brief. Never decide either way alone.

## 2. Find what exists
For each noun in the task (a screen, a status, a role, a document, an integration):
- the screens, routes and jobs that show it or act on it;
- the rule the code applies today: the guard, the condition, the default;
- **a precedent:** an existing implementation of the same kind, such as a sister integration, the
  same filter on another list, or the same button on another portal. When one exists, the task
  follows it. Say "done like <precedent>" in the brief instead of asking, unless the task says
  otherwise.

Also read, here and not later:
- the task's attachments and linked specs, which are part of what is asked;
- the tests and ADRs that assert something the task would change;
- **who decided the line the task changes** (`git log -S`, the commit, the card it names). The brief
  says it: a person's decision, by role and date, or a pick the build made and nobody was told of. A
  person's decision changes only by the card's own words or an answer;
- the card's own branches and PRs. Work that is finished and not in the branch the tester uses is the
  brief's first line: a card can come back as "not solved" because it was tested without its fix.
  Where the work is comes from git (`git merge-base --is-ancestor <commit> origin/<target>`, and the
  commit that is deployed there), never from a note in the card's files, which may be older;
- **on a card the tester sent back, what happened to the tester's own record** (that order, that
  row): its data and the logs of its hour, in the environment it was tested in, read-only, the way
  the project allows. It is read before the cause is written, and goes in the brief's `returned:`
  line. "Cause unknown" stands only beside what was read, or why nothing could be;
- under `/task` with a `git` block, the rules that exist only on a PR target branch (`/task`
  Phase 3).

## 2b. What it is in the business — read the task as its product owner would
A card or a product owner's file says what is new. It rarely says what the business already
assumes, and the person who wrote it expects that part to be understood. Read it as the product
owner, the business analyst, the architect and the designer at once, not as a list of words to
build.
- **Name what it is, in one sentence: "X is a kind of Y, differing only in Z."**
  - "A manual carrier is a carrier, without the API, the webhook and the carrier's parcel number."
  - "A storage merchant is a merchant whose goods sit in our warehouse."
  - "Created as Confirmed is an order tag."
- **A kind of Y inherits everything Y does in the system.** Find every place Y appears by searching
  the code, never from memory: pricing, the price freeze, documents and prints (waybill, invoice),
  list filters and search, reports and exports, money (wallets, collection, settlement),
  permissions, notifications, the API, every portal. Write it in `study.md` as a table, one line per
  place: `inherits` (built like Y) / `differs because <Z>` / `question`. The brief shows the table.
- **And every action on it, not its birth alone.** A rule about a record is checked on every action
  the product has on that record: create, edit (each kind of field, the count, the price, a part
  added or removed), repeat or copy, exchange, return, part delivery, cancel and reopen, an outside
  system sending it again, import, the API. Cross them with every kind of record the rule meets (an
  own order, a partner's). A rule built for creating and lost on editing is half built, and it shows
  only after release. The list is § 6's `Actions` table.
- **Inheriting is not adding scope.** It is what the thing is. A manual carrier priced, printed by
  its name and filtered beside the other carriers is the definition, not an extra. A place is a
  question only when Z truly changes its meaning there, or the business could reasonably go either
  way.
- **Walk it as the people who meet it.** Write the day of each person who touches it, end to end:
  the employee who creates it, the one who ships it, the merchant, the marketer, the customer who
  receives the parcel, the accountant at the end of the month. Every step must read right to
  someone who knows the business. A waybill that says "manual" where the carrier's name belongs, or a
  filter that hides the thing from its siblings, fails this walk; fix it in the plan, before code.
- **A card that asks for an explanation, a review or a list gets that, and stops there.** The study
  answers it, with what it found as a list. No repair plan and no requirement list for a repair: what
  to repair is the person's next word, and gets its own brief.
- **Decide like the product owner.** Most cards come from the product owner's files, and the
  product owner is not asked about every detail. Where the business answer is clear from the definition, today's rules
  or a precedent, it is decided and written under the brief's decisions, not asked. Ask only what a
  person who knows this business would still ask.

## 3. Scope: every place the change applies
List every other place the same thing appears:
- other portals (admin, merchant, marketer, customer);
- other roles;
- other lists, exports, prints and reports;
- the API and the mobile app.

The places § 2b's table marks `inherits` are in scope: build them. A place the task does not name
and the definition does not settle becomes **one question with the list**: "also in A, B, C?".
Never add a place outside the definition and the task. Never leave out one either of them implies.

For a bug, also run the similar-bugs search here, so the brief lists every site with the same
cause. It is two searches:
- the literal buggy expression across the code;
- every place § 2b lists for the thing the bug is about (each list, filter, report, print, export,
  log and portal that shows or counts it), checked for the same wrong behaviour. A place that does
  the same wrong thing is the same bug, whatever its code looks like: the reported screen is one
  example, not the scope.

They are fixed together, as one bug, without a further question, and listed, where they serve the kinds
the bug was proved for. A place that serves another kind of customer or record passes
[`refute-before-report.md`](refute-before-report.md) § 0 first: a rule exempts it, or it is a question. A site found later by
either search is the same bug. A different fix (a redesign, a changed rule) is a question.

## 4. What already exists — counted, not guessed
A rule that holds for new records meets the old ones on the day it ships. Count them on live data,
read-only, the way the project allows it:
- how many rows do not meet the rule (records it would refuse, or that lack what it needs);
- how many open records would compute differently from now on, and by how much;
- what an existing record gets the first time the new action, or a new door to an old one, is pressed
  on it: each figure it would move, with an example (a bulk button that gives an old refusal its
  refusal cost moves money no single press had moved yet);
- what happens to each group: repaired first, kept on the old rule, or changed, and who said so.

The numbers go in the brief (`Existing:`), with the query in `study.md`. Where this session may not
read live data, the query is handed to the person and the brief says the count is missing; a rule
about money, access or what is accepted is not approved without it. Nothing exists yet, or no record
changes → one line says so. Whether old records change is decided by § 1, § 2 or the card, and asked
only when none of them says.

## 5. Conflicts, and gaps in the card itself
Compare the change with § 1 and § 2: today's rules, tests and ADRs, and target-only rules. If it
changes something that exists today, the brief says so plainly ("today X; after this, Y"), never
silently.
- **The task states the new rule:** it is built. The task is the newer word; the brief lists the
  change as a decision, with the tests and ADRs that pinned the old rule, which the build updates in
  the same change. Migrations and new copy are built too and listed for the person's approval.
- **A decision of ours never widens the card over a recorded rule.** The card grants an exception to
  one case, a recorded rule covers its siblings: the siblings keep the rule. Taking the exception
  further is not inheriting (§ 2b), it is a new rule: it is not built, and where it is worth telling
  the brief names it as our own addition, not asked for by the card, with the rule it would change.
- **Ask before building only when** (a) the change can break something outside the task: money
  already booked, someone seeing or doing what they may not, data lost, an outside system (a
  carrier, a store) behaving differently; or (b) the task leaves its rule unstated, so two readings
  give different outcomes. Then it is one of the brief's questions: "today X; the task says Y —
  intended, and it affects Z?".

**The card has gaps too, and its owner wants them before the build.** List what the card leaves
unsaid, where it contradicts itself or another of its files, and what it would break if built as
written (an action it forgot, a group in § 4, a sibling rule). Each gap carries our proposal and is
either *decided*, with the sentence, rule or precedent that decides it, or a candidate question
(§ 6). They are the brief's `Gaps:` lines: the owner corrects the card, not the build.

## 6. The questions and the brief
**Questions:**
- one list, numbered;
- each answerable with a word or a choice, and each explains itself: what the system does today,
  written out (never "as today"); an example with names and numbers; then the options, what each
  one changes, and the recommended one marked. A reader who cannot picture the choice cannot
  answer it;
- for each, the nearest sentence the sources hold and why it is not enough.

**Questions, in two stages.** Each needless question costs the person an answer and the card a wait.

*Stage one, the writer.* Read every source whole first: the card, its comments, every attached or
linked file, the answers given so far (on sibling cards too), the business rules, what the product
does today. Until the last one is read, note candidates, never questions. A candidate that the
definition (§ 2b), a recorded rule, a precedent or a technical judgement settles is a decision, and
goes in the brief as one; so is a point a spec leaves to the team. The rest become questions only
once these lines can be written for each in `questions.md`, beside the brief. When `not enough
because` cannot be written, the search is not finished. When `today` cannot, the product was not
read. `today` tells what happens now, step by step, to someone who has never seen the code; "as
today" («زي النهارده») is refused anywhere in a question that goes out:

```
writer: <who wrote the questions>

## Q1 · <the question>
- today: <what the product does now, written out>
- example: <a case with names and numbers>
- options: a) <choice, and what it changes> (recommended) b) <choice, and what it changes>
- searched: <sources> · <words>
- nearest: "<quote>" — <file § or comment date>
- not enough because: <one line>
- second reader: answered | smaller | open — <quote and place, or why> (<who>)
```

*Stage two, a reader who did not write them.* A fresh agent gets the sources and the bare questions,
with the prompt in [`question-second-reader.md`](question-second-reader.md) word for word, and never
the brief or the writer's reasons. It tries to prove each question needless. Its verdict is copied
into the last line as it gave it: `answered` drops the question and becomes a decision with that
quote; `smaller — ask: <what is left> · "<quote>" — <place>` leaves only the uncovered part; `open`
goes out. `answered` holds only when the quoted sentence answers this very question: put the two
side by side. A sentence about something beside it (the price at the sale, when the question is who
books the cost) is an inference, and the question goes back to the reader as open. Otherwise the writer never overrules a verdict: a disagreement is a new line of evidence and a new
read.

`python3 .claude/scripts/questions-check.py <folder>` (`~/.claude/scripts/` where the project has no
copy; `--required` when the brief has questions) must exit 0 before any question is shown or posted;
only what it prints under "May be sent" goes out. The dropped ones stay in the file and reach the
person under "Answered from the files", one line each, so a wrong reading is corrected. Many dropped
means stage one stopped reading early: name the source it missed. A brief with no question has no
file and needs no second stage.

**The brief** is written in the person's language, plain, no code terms unless asked:

```
<task title>
Problem:      <one line — what is wrong or missing today>
We will:      <one or two lines>
Steps:        1. … 2. …
Not changing: <what stays as it is>
Existing:     <n rows do not meet it, n open records change, what happens to each>      (§ 4)
Gaps:         <what the card leaves unsaid, contradicts or would break — our proposal — decided by
              <source> | Q<n>>                                                          (§ 5)
Where:        <the screens / portals / roles it reaches>
To approve:   <every new or changed string, counted and written in each language · every migration by
              name, those already on the card's branch included · every saved figure that will differ>
Test it:      <how a person checks it>
Questions:    1. … (options)        (none → "none")
```

A small task (one label, one condition) keeps `Problem`, `We will` and `Questions`, and drops the
rest. `Existing`, `Gaps` and `To approve` with nothing in them are dropped from any brief.

**`To approve` is looked for, not waited for.** The person is here now and is not here at night; what
the build finds later stops it or lands on them in the morning. Before the brief is shown, walk each
screen the card reaches and write the sentence for every state it can end in: done, done in part,
refused (each reason), too many or too large, nothing to show, still working. A string, a migration or
a changed figure that first appears after the approval is a miss of the study: the build goes on with
the best wording, lists it once at the end, and `What we learned` names the state nobody walked.

Under `/task`, the approved brief grows into the plan of the card's task file
([`task-file.md`](task-file.md)): `Problem` and `We will` become `Asked`; `Where` becomes
`Changes`, each place with the search that found it; `Not changing` stays; `Existing` and `Gaps`
become `Risks` or answered `Questions`; `Steps` gain a check each, and `Test it` is the last step's.
The brief's body then moves there, and `brief.md` keeps its header.

**A task that changes a screen** also carries, in the brief, how the screen will look in use. Before
any look reaches the person, it is checked against the screen it sits beside and these rules, and a
second reader (a design reviewer, not the builder) signs it:
- the form sits on the project's grid (where the project writes one down, e.g. a screen-composition
  pattern, that rule wins): equal columns, a field spanning more only when its content is long by
  nature, no field alone across a desktop row;
- related fields share a row (a name with the phones, a governorate with its city);
- rows fill in order with no hole mid-row; only a section's last row may leave columns empty, and its
  fields keep their width; labels aligned, the field height and spacing of the sibling screens;
- the primary action obvious; every state (empty, loading, error, long text) drawn.

**A second reader for the brief — every brief, under any `askPolicy`.** Before the brief is shown,
approved or pushed as ready, an independent reader who did not write it reads the card, the files it
came with, the brief and the code it names, and does two things:
- answers "what would the product owner expect from this card that the brief does not cover?" Each
  gap becomes a line in the § 2b table, a decision, or a candidate question that goes through both
  stages;
- checks every conflict, decision and count the brief claims against its source: the line must exist
  and say what the brief says, and a product owner's answer dated after a file is the newer word,
  not a conflict. An empty `Actions` cell is a gap, and so is an action the product has and the
  table does not name.

Every finding is closed by the one who studied the card, with its evidence, **in the line it is
about**: the line is rewritten, never a correction added under it, so the brief says one thing. What
it said before goes to `study.md`. Then the header gets its `second read:` line, and two checks run
before the brief is shown or pushed:
- `python3 .claude/scripts/task-file.py brief <folder>`: the status, the second read, and no person's
  name, email, phone number or key in the card's files (customers' and shops' names too, once they are
  in `.git/info/task-file-names`);
- the list's shape, when there is one: the project's `studyCheck` (`/task` § *Board flow*), else
  `python3 .claude/scripts/requirements-check.py <folder>/requirements.md --study`. A section the close
  would refuse is found now.

The questions are stage two's, read before this one, since this reader sees the brief. A batch gets
one reader of the questions for all its cards, so a question two cards share is asked once, and one
reader of the briefs for every six cards.

**The requirement list.** A card that comes with a spec (a user story, an md file, a long
description) or reaches more than one door or role gets, beside the brief, `requirements.md`. A
small task (one label, one condition, one screen) gets none: its brief's `Steps` are its list, and
`/task` Phase 6 closes on them. The brief's header says which (`requirements: list | steps`), so a
card that needs a list and has none is caught at the close (`requirements-check.py --required`). When the project ships `.claude/templates/card/requirements.md`, that file
is the list's shape; otherwise it has these sections, each filled or saying in one line why it is
empty:
- **`started: <YYYY-MM-DD>`** — its first line, the day the list was written.
- **What it is** — the § 2b sentence, "X is a kind of Y, differing only in Z".
- **Places** — the § 2b table: one row per place Y appears, the search that found it, and
  `inherits` / `differs because <Z>` / `question`.
- **Actions** — § 2b's table, one row per action and one column per kind of record. A cell closes as
  `R<n>` (the line that holds it), `built <path:line> + <test>`, or `not affected — <why>`; `gap` or
  an empty cell is open. A task that changes no record writes `none — <why>`. The project names its
  actions and kinds of record once, as `actions` and `recordKinds` in `.claude/task-flow.json`; then
  every action is a row or is named on one `Left out: <a>, <b> — <why>` line under the table, and
  every kind a column or on one `Kinds not touched: <a>, <b> — <why>` line; a `none — <why>` table
  still needs the `Left out:` line naming every action. Without that list a
  forgotten action leaves no empty cell for anyone to find, so the project writes it once.
- **What already exists** — § 4's counts, and what happens to each group: a table `| <group> | <how
  many> | <what happens to it> |`, every count a number, or `none — <why>`.
- **Gaps** — § 5's list: a table `| G<n> | <gap> | <proposal> | <state> |`, the state `decided —
  <the sentence, rule or precedent and where it stands>`, `answered — <…>` or `asked — Q<n>`, or
  `none — <why>`. An asked gap's question is in `questions.md` and went through both stages; one the
  second reader answered from the files is decided, never asked. The list is checked at the close,
  so a gap still `asked` keeps the card open until its answer is written on the row as `answered —
  <answer> (<role> <date>)`.
- **Doors and roles** — every way in (each screen, portal, scanner, import, API, webhook) and
  every role that meets it, with what each may and may not do.
- **The walk** — the day of each person who meets it, a few lines each.
- **Cases** — what a tester tries that the spec does not spell out: for anything saved, save →
  reopen → the value is there, edit again → the earlier values hold, remove what was just added;
  for a number or a unit, the boundary and the unit switched back and forth; for a fix, the
  reporter's own steps in the running app; for a print or a screen, long text, a long code, an
  empty field, many lines, a second sheet, two records in one print.
- **Design elements** — only with a design file: one row per element of the file (`matches` or
  `question`; drop nothing, add nothing), a row per case the file does not show (decided by the
  file's own logic, or a question — never an invention), and the path of a shot of our render
  beside the file. No design file, no section: an empty one is refused.
- **Requirements** — the spec broken into numbered lines, one rule × one door each — every screen,
  door, portal and outside entry the rule reaches (a rule the spec gives "every door" is one line
  per door). One line each, its status last:

  ```
  R3 · § 3 · the image door asks the currency step · open
  ```

  The status starts `open` and closes as one of:
  - `built <path:line> + <the test that holds it>`;
  - `question <n> — answered: <answer> (<role> <date>)`: an answer that brings the line into this
    card turns it into a line to build; one that defers it leaves it here;
  - `skipped — approved by <role> <date>`: who may approve it, a role (the product owner, the
    owner) or a name; the task file writes a role ([`task-file.md`](task-file.md)).

  A table with a `Status` column works the same way. `requirements-check.py` reads this section and
  the `Actions` table, and refuses a list started from 2026-12-19 on that has no `Actions`, and one
  started from 2026-12-22 on that has no `Gaps` or `What already exists`. On such a list it also
  reads `Places` (every row a search and a verdict) and `Gaps` / `What already exists` as above, and
  refuses a line still holding a template `<…>`; an older list keeps the shape it was written in.

  The project's own shape is the fenced block of `.claude/templates/card/requirements.md` (the
  baseline ships one; copy the block, not the file around it); at
  the close, `task-file.py record` copies `Actions`, `Gaps` and `What already exists` into the card's
  task file, so the record of what the change does beyond its own words is committed with the code
  ([`task-file.md`](task-file.md)). A change with no card writes them into its own small task file
  (`.claude/templates/card/record.md`) and is checked with `requirements-check.py <file>
  --change-record`.

The brief's `Steps` are the short form for the person; this list is what the build is checked
against (`/task` Phase 6, and the standards gate's Step 2 for a direct run), whatever shape the
build takes — one dispatch or many slices. The second reader checks the list against the spec too:
a spec line with no list line is a gap.

**An improvement task** carries its decision card in the brief, after `We will`
(`decide-before-change.md` § 8). That covers performance, refactor, scale, database, architecture
and a new technology, and any task whose solution needs something the project does not run today.
Under `technical: ask` which option to take is one of the brief's questions, and the brief's
approval approves the card; under `technical: decide` the brief carries the recommended option as
decided, and the end report lists it (`ask-policy.md` § 3, § 5). Under `--yes`, a recommendation
that adds no moving part and is not one-way is not an open question (`decide-before-change.md` § 8).

## 7. Answers and approval
- **Answers go into `brief.md`**: each question gets its answer, who gave it, and when. The brief's
  lines change to match.
- **Approval is the person's OK on the brief as it stands**, asked under `askPolicy` `plan:
  approve` in the same batch as the questions. Under `plan: no` the brief is shown and nothing
  waits on it: once its questions are answered (or it had none) its status is `approved`,
  recorded `approved by the run (askPolicy: plan=no) <date>` (`ask-policy.md` § 3–4). Under `plan: approve`
  an answer can count as approval:
  - **It counts** when it settles only what was asked and adds no work. The revised brief is shown
    back in one line, and the status becomes `approved`. The record says `answers added no work`,
    never that the person said OK.
  - **It does not count** when it adds scope, a place or a step. The status becomes `awaiting
    approval`, the revised brief is shown in full, and the run waits for an OK.
  - **Under `/task`, the OK and every gate approval come from the person in the chat.** The plan
    is not on the card, so a card comment can only answer the questions posted there.
- **What makes a brief stale.** Only a human comment that changes what is asked: new scope, a new
  place, a changed requirement. These do not make it stale; they update `brief.md`:
  - a comment that only says OK (under `/task` it does not approve either);
  - a comment that only answers the brief's own questions;
  - a gate approval;
  - a tester's comment reporting the approved brief not met.
- **A direct run** (`/add-feature`, `/fix-bug`): print the brief, and wait as `askPolicy` says:
  for its questions, and under `plan: approve` for the OK.
- **Under `/task`:** the brief is shown to the person, never posted. Only its questions go on the
  card, and each answer given in the chat is posted under them in one short line (`/task`
  § *Board comments*). The brief, the answers and the approval are recorded in `brief.md` and
  pushed (§ 0). A card is built only when its status is `approved`.
- **`--yes`:** skips the wait only when the brief has no questions.
- **`--plan`** (`/add-feature`, `/fix-bug`): the study and the approved brief come first. The plan
  file then **embeds** the brief, answers included, and the study's notes in its `## Context`, so
  it stands alone in another tool or on another machine. Its `## Outputs` include the record files
  and, when the brief changes a rule, the two rules files (`plan-flag.md`). The brief is for the
  person; the plan file is for the executor.
- **`/fix-bug --fast`** (typed by the person: production is down): prints a one-line brief and
  skips the wait unless it has an open question. Nothing else skips the wait on its own judgement;
  the project's `askPolicy` is not the run's judgement but the team's written choice.
- **No brief at all:** only for a change with no runtime effect, such as a typo or docs.

## 8. Business rules — keep them current
When the approved task adds, changes or removes a business rule, the build's commit updates
**both** files:
- **`ai/business-rules.md`** — the current state. Edit the rule in place, in its area section, with
  where it is enforced (`file:line`). Never leave the old wording beside the new.
- **`ai/business-rules-history.md`** — append only. One line per change:
  `<date> · added|changed|removed · <area> · <rule before> → <rule after> · why · <card> · <branch>`.
  A rule the study read from the code for an area the file did not cover yet is recorded as
  `added · … · (recorded from code)`.

A rule change that leaves **either** file untouched is unfinished. The business reviewers report it
(`@workflow-integrity`, `@domain-model-auditor`, `@business-auditor`).

## 9. Keep the record in the project
Under `/task` the record is the card's task file ([`task-file.md`](task-file.md)); this section is
a direct run's. The change carries its record in `ai/features/<YYYY-MM-DD>-<slug>/`, committed with
the code in the same branch (`ai/features/_index.md` explains the folder). The record is written in
the repository's language: where the project keeps its repo text in one language and the brief is
in the person's other one, the committed `brief.md` is that brief translated, never a second
language in the repo.
- `brief.md` — the approved brief, with every question, its answer and who gave it;
- `questions.md` — the questions with both readings, the dropped ones included (§ 6), when there were
  any;
- `study.md` — the study's notes (§ 10);
- `requirements.md` — the requirement list (§ 6), every line closed `built`, `question` (with its
  answer) or `skipped` (approved by name);
- `design.md` — how it was built: components, API endpoints, data changes, screens, and why this
  shape. `/add-feature` takes it from its design (from `plan.md` at T1). `/fix-bug` writes the cause
  and what the fix changed, where and why;
- `acceptance.md` — the acceptance criteria. For a bug, the expected behaviour and the regression
  test that pins it.

Then append one line to `ai/features/_index.md`:
`<date> · <title> · <card> · <branch> · ai/features/<YYYY-MM-DD>-<slug>/`.
The PR links live in the card's `brief.md` header (`pr:`, § 0), since a card may open more than
one. A later change to the same feature reads that folder first and adds a new one.

## 10. Study once — the design starts from it
The study is paid for once. Its findings are written down, and everything after it reads them
instead of searching again.
- **`study.md`** holds the evidence the study gathered:
  - each file and line read, and what it showed;
  - the rules of the area;
  - the precedent and its paths;
  - the list of places;
  - the existing data;
  - the conflicts;
  - every question with its answer (`questions.md` holds the two readings).

  It is notes with paths, not prose.
- **Reuse:** `@product-analyst` and `@architect` get `ai/runs/<run-id>/study.md` and `brief.md` in
  their dispatch.
  They start from them and read only what the study does not cover. A search it already recorded
  is not run again.
- **When it goes stale:** a `study.md` pulled from the shared branch is reused like a local one;
  a missing one is re-run (§ 0). A study is refreshed when a human comment changed what is asked
  (§ 7). `/task`'s own comments never make it stale.
- **Size to the task:** read the paths the task's nouns lead to, not the whole codebase. A one-line
  change gets a one-paragraph study.
