---
purpose: Everything of /task that one ordinary card does not need — the board's settings, the batch and its sessions, add, status, parking, the write-back's failures, and the full path with every stage and the whole panel, which runs only when a person asks for it. commands/task.md is the page a card is built from and names the section to open here.
---

# /task: the sections one ordinary card does not need

> **Read the one section [`commands/task.md`](../../commands/task.md) names.** An ordinary card is built from that page alone.
> A brief, a study, a requirement list or a run record below belongs to the **full path**, which only a person asks for
> (`--path=full`, «المسار الكامل»). For any other card read "the card's file" there; its close is `card-file.py check`.
> Scripts are named `.claude/scripts/<name>`; where the project has no copy, `~/.claude/scripts/<name>`.

## Board flow (`.claude/task-flow.json`, optional, tracked)

```json
{
  "pickFrom": ["Fixing", "Approved"],
  "fixLists": ["Fixing"],
  "labelRoutes": [
    { "label": "Bug",         "to": "fix-bug" },
    { "label": "Feature",     "to": "add-feature" },
    { "label": "UI/UX",       "to": "enhance-ui" }
  ],
  "priorityLabels": ["Urgent", "High"],
  "onlyMembers": "me",
  "start":    "In Progress",
  "review":   "Testing",
  "done":     null,
  "addTo":    "Backlog",
  "waitIn":   "On Hold",
  "sessionPerCard": true,
  "askPolicy": {
    "technical": "decide",
    "business":  "ask",
    "plan":      "approve",
    "midRun":    "park",
    "report":    "end"
  },
  "git": {
    "branchFrom":     "origin/main",
    "branch":         "<type>/<slug>",
    "worktree":       "../worktrees/<slug>",
    "prTo":           ["staging", "main"],
    "conflictBranch": "merge/<branch>-into-<target>"
  }
}
```

Names match the board's lists and labels whatever their capitals. No file, or a key left out: the provider's defaults in
[`task-providers.md`](../integrations/task-providers.md). `start` / `review` / `done` that match no list: halt before the
start-move and name the lists that exist.

| Key | Says |
|---|---|
| `pickFrom` | the lists `next` takes from, first list first, top card first. Never any other list; an explicit URL or key runs any card. `--from=<list>[,<list>]` («من Fixing بس») narrows one call to the named lists, in that order: one outside `pickFrom` is taken on the person's word and the first line says so; one that matches nothing halts and prints the lists |
| `priorityLabels` | highest first, across all pick lists, before list order. A native priority field (ClickUp, Jira, Linear) counts as a label |
| `onlyMembers` | below |
| `fixLists` | lists the tester sends cards back to. The tester's latest comment is the repro and the card goes to `/fix-bug` whatever its labels, with no new approval when the comment says the approved brief is not met. A comment that asks for something new is a change: brief it and approve |
| `labelRoutes` | the first entry whose label is on the card names the command. Other labels are context. None matches, or the command is not installed: `/do --route-only` |
| `waitIn` | where a card waits with open questions; absent: it stays where it is |
| `shareBriefs` | whether briefs travel on the `task-briefs` branch (§ *Board comments*). Absent: shared on GitHub unless the repository is public; elsewhere ask once and write the answer here |
| `sessionPerCard` · `sessions` | a session for each card of a call that builds several (absent: `true`) · how many side by side (absent: 2) |
| `taskFile` | the card's file, `<key>` for the key; absent: `ai/tasks/<key>.md` |
| `actions` / `recordKinds` | every action and kind of record the product has (`["create", "copy", "return", "import"]`, `["own order", "partner's order"]`). `requirements-check.py` refuses a requirement list that neither holds nor leaves out one, with its reason |
| `closureCheck` · `studyCheck` | the project's own check at the close, and when the study ends. `<key>` and `<worktree>` are filled in already quoted, so no quotes around them; it runs in the main checkout, so a check that reads the code needs `<worktree>`. Absent: `.claude/scripts/card-closure-check.*` when shipped, else `requirements-check.py` (`--study` for the study) |
| `askPolicy` | when a run stops to ask: [`ask-policy.md`](ask-policy.md). A brief with an open question is never built, whatever it says |
| `addTo` | where `add` creates cards; absent: the first list outside `pickFrom`. Never a pick list unless the person names it |
| `reviewListId` | the tracker's id of the review list. `card-record-gate.sh` refuses a move there while the card's record does not hold; without the id, only a move by status name is gated |
| `done: null` | the run never moves past `review` |

**`onlyMembers`** limits `next`, `--drain` and `refine` to cards whose members are exactly one account: `"me"` is the account
the token belongs to, asked of the provider once per run (the *me* call in `task-providers.md`), or a list of ids. Ids, never
display names. The script applies it, never your reading: `python3 .claude/scripts/task-briefs.py members --me=<the token's id>`
(or `--only=<ids>`), cards as JSON on stdin (`key`, `members`), prints `take <key>` or `skip <key> — <members>`. A card with no
member, another person or two people is skipped, and every skip is listed in the report. A URL or key still runs any card; the
first line says whose it is.

### The `git` block

Absent: commit where the session stands. `CLAUDE.md`'s own rules win over the block; name the disagreement.

- **`branchFrom`**: fetched first, one fresh branch per card. Card 2 never stacks on card 1. **`branch`**: `<type>` is the
  Conventional Commits type, `<slug>` a short ASCII slug of the title.
- **`worktree`**: `git worktree add -b <branch> <dir> <branchFrom>`, so the shared checkout stays on its branch. Removed once
  the branch is pushed, except a parked card's (until it resumes) and that of a card in its own session (until the dispatcher
  read it there). Ignored files its tests need: `envFiles` in `.claude/testing.json`.
- **`prTo`**: after the checks, push and open one PR per target. `/task` never merges one: that is `/merge-to`, typed by whoever
  releases. The PR body is the card's link and its task file.
- **A target other than `branchFrom` holds `branchFrom` first.** Before a card merges into it,
  `git rev-list --count origin/<target>..origin/<branchFrom>` is 0; else cut `merge/<branchFrom>-into-<target>` from the target,
  merge `origin/<branchFrom>` into it and merge that first (the person's word to merge the card covers it). **Never cherry-pick
  a card onto a target:** the original commits stay outside and the gap grows with every card. A squash-only target cannot hold
  `branchFrom`: say it once, skip the step.
- **`conflictBranch`**: a conflict is never fixed on the card's branch, which would carry the target's history into its other
  PRs. Cut this branch from the target once it holds `branchFrom`, merge `origin/<branch>` into it, resolve, push, open the
  target's PR from it and close the card's own PR there as replaced. Read both sides of each hunk; never one generic rule over
  files (ours, theirs, search and replace). Then run the specs of every resolved file and check what breaks with no marker:
  locale files hold the same keys, migrations run in order. Lint and types do not prove a resolution. A guard that fails only
  because of how the commits arrived goes to the person, never edited to fit.
- **A push or PR refused** (hook, auth, network): print the exact `git push` / `gh pr create` lines, go on to the finish with the
  branch in the report, and add `pr=FAILED(<reason>)` to the audit line.

## Words after the ref — test level and comments

One word at the end covers every card of the call. `python3 .claude/scripts/test-level.py words <the arguments>` returns the
level, the comment switch and the rest. The levels: [`test-level.md`](test-level.md). `/task` says the level, passes it on as
`--test=<level>`, sets it in the card's worktree and clears it after.

- **`--test=once`** · «مرة واحدة» · «التيست في الاخر» (read by `/task` itself). **The default for more than one card** where `git.prTo`
  has an integration target, without asking. Each card runs its own checks only (`testing.json` `card`; else the tests that prove
  it, red then green, the test files it changed, a type check of each package it touched, lint, format and secrets on its files,
  and the project's whole-tree rules), once when the code is whole and once after the fixes. A test that only imports a changed
  file, and end-to-end tests beyond the card's own, wait: a shared file reaches everything, which is no reason to run
  everything. The batch is tested once on the integration branch, the only run that sees two cards break each other.
  - A session that builds one card of several, or cannot tell, takes `once`.
  - «كل كارت لوحده» / `--test=stage2` tests each card. A card that ships ahead of the batch is tested alone first.
  - What the joined test finds is fixed on that card's own branch (`/merge-to` § *Where a fix goes*), never in a new PR; then only
    what failed and what the fix reaches runs again.
  - What the project keeps for a person's word before a merge (a migration, a sign-in change) still waits for it.
- **`--no-comment`** · «من غير كومنت»: no tester comment, no PR comment. Moves, questions and answers still happen; the report
  carries what the comment would have said.
- **Local test results never reach the card or the PR**: one line per card in the report, `<key> — tests: stage 2 — PASS`, and
  the audit line.
- **A red stage stops the card** and its PR is not opened. Under `ready`, the order of draft, push, mark and PR is in
  `test-level.md`: a push to a ready PR starts CI before the mark lands.

## Drain mode (`next --drain`, several refs, a refined batch)

**A call that builds more than one card opens a session for each**: this session, the **dispatcher**, understands, opens, checks and
reports, and builds nothing. A single ref is built where it is typed. A card's own session builds its one card and opens none.
The cards are built here, one after another, each closed before the next is fetched, only when:
- the call says `--here` («هنا»);
- `.claude/task-flow.json` says `"sessionPerCard": false` and the call has no `--sessions`;
- `claude --help` does not list `--bg`. Never fall back to agents.

The run's first line says which it is, and why when it is here: `5 cards: a session each, 2 at a time`, or `5 cards: here, one
after another (no claude --bg on this machine)`.

**Never as agents of one session.** A card handed to an agent comes back as a summary of a hand build. One card is one run, never
sliced across agents; the build splits its own work inside that run.

**Only understood cards are built.** One with an open question gets it posted and moves to `waitIn`; one with none waits for the OK
under `plan: approve`, or is built under `plan: no`. `/task refine` first, answered once, is the fast way. The approved brief is the
person's consent; `plan-critic` still reads the design above trivial, and at T3 `/add-feature`'s H1 and H2 stay with the person
unless `tierGates` is `brief`.

**The drain** re-reads the pick lists before each card and takes no card twice. It ends when no unseen card is left, when
`--max=N` cards were **built** (default 5; briefed and skipped do not count), or when a card halts: nothing new starts, open
sessions run to their end.

### Each card in its own full session

1. **Understand everything first** (§ *Refine mode* over the batch): every answer is in the card's file before its session opens.
   A running session does not take an answer relayed by another session as the person's.
2. **Order the cards.** Two that share a file, table or flow run one after the other, the second cut after the first is pushed; the
   rest side by side, at most `sessions`. Read free disk and memory before each opening.
3. **Open it**, with the permission mode, model and effort the person works under (without them it takes the saved settings):
   ```
   python3 .claude/scripts/card-sessions.py open <card-key> <ref> --title="<short title>" --mode=<permission mode> \
     --model=<model> [--effort=<level>] --words="--test=<level>" --beside="<the other cards in flight, and what they touch>"
   ```
   It prints the id and writes it in `brief.md` (`session:`). The text it sends is in the script, never retyped:
   "This session is the card's own: build this one card here and open no session", nobody is there to answer, and so on.
   `--words` takes only what applies to a card (`--test=once` when the call has no test word, `--no-comment`, `--review-only`,
   `--to=`, `--ask`), never `--here`, `--sessions`, `--drain`, `--max`, `--from`. No `worktree` in the `git` block: `--no-worktree`.
   **Small cards may share one session** (`Size: line` or `small`) when the project's rules do not ask for one each: once the first
   is read, `card-sessions.py resume <id> "/task <ref> --test=<level> The brief is approved. The same terms as the card before."`,
   and that id on the card's `session:` line. Each keeps its own branch, record and PR.
4. **Wait** with one background command per card, `card-sessions.py wait <id>`: it also sees a session whose turn is over while a
   server it left keeps it listed as working.
   - `blocked`: tell the person at once, in one line: the card, the question, where to answer (`claude attach <id>`). Never answer
     for them. The other cards go on.
   - `failed`, `stopped`, or a task file not `done`: say so with the end of `claude logs <id>` and `task-file.py where`. Opened again
     with the same line, it goes on from the file.
5. **Check each card yourself before telling it as built**, in the worktree its session left (the red run and the reviews are
   nowhere else): `python3 .claude/scripts/card-file.py check <file> --base=<branchFrom>`, or for `--path=full` § *Phase 6*'s checks; and
   the PR's own state. Another second reader only when the record holds none. Findings go, all at once, to the card's session:
   `card-sessions.py resume <id> "<findings>"`, never a bare `claude --bg --resume`, which opens a copy of a session still going down.
   Then the wait again. The worktree is removed once the card is read and its findings fixed.
6. **Join the batch once.** The sessions open only the PR into `branchFrom`'s side. When the last card is read:
   `python3 .claude/scripts/join-cards.py <target> <branch>…`, run again until it ends. It takes `branchFrom` in, merges in migration
   order, runs the joined test and opens one PR, never merged. It stops for a conflict with two meanings, a red test (fixed on that
   card's branch) or a pair nobody read.
   **The pairs:** every two cards that share a file, the target counted as one more branch. Read the two changes together, as the
   behaviour they make between them: a gate one adds that the other's door does not pass, a name a resolution dropped, two
   migrations safe in one order only. A fault of one card is fixed on its branch; one the two make together, on the branch that
   lands second, with the other taken in. The report says how many pairs were read.
7. **One report at the end**, the chat form of § *Refine mode* step 6: the person reads this one, not the sessions'. Cards built, with
   their PRs; cards waiting, on whom; then what the person must decide now, with every `open` note of every card, whole
   (`python3 .claude/scripts/task-file.py report <task file>`). The dispatcher writes the answer on its row in the card's task file
   and pushes that file alone on the card's branch (merged already: on a `docs/` branch). Then `claude stop <id>`.

### Parking

A card stops mid-build at a T3 gate, on a question the build raised (`NEEDS_INPUT`), or on a decision card a command returned. A
question holds out only the piece its answer changes, with what depends on it: the rest is built first. Under `midRun: ask` ask the
person in the session; no answer, `midRun: park` or a drain: park.

1. **Keep the worktree**, with its run folder, baseline, holdouts and red runs. Commit the code as a local WIP commit without
   `ai/runs/`, and push it **only** to `wip/<branch>` (`git push origin HEAD:refs/heads/wip/<branch>`), so the card's branch and PRs
   keep their last good state.
2. Post the question on the card (§ *Board comments*). A gate's summary, and a decision card's evidence and costs, go to the person
   only.
3. `brief.md`: status `parked at <gate|question|decision>`, with `run:` and `worktree:`; push it. The task file: `State: parked`. The
   card moves to `waitIn`. Take the next one.

**Resuming.** The answer or the gate goes into `brief.md` (a pick under its card's key, and into the command's own store,
`decide-before-change.md` § 9), and is pushed; an answer given in the chat is also posted, a gate never. Status `approved`; the card
returns to its origin list, or to `start` when the work goes on now.
- **Same machine:** in the kept worktree. `/add-feature` and `/fix-bug` get `--resume=<run-id>` from `run:`; any other command is
  dispatched again without it, after the brief and store writes are folded into the WIP commit, and builds the picks.
- **Another machine:** the run cannot resume. It starts over from the approved brief, in a worktree cut from the card's remote
  branch when it exists, else `branchFrom`. `wip/<branch>` is reference only. Gates are asked again: their files are written again.

A finished run squashes the WIP commit into the card's own before the push and deletes `wip/<branch>`. A worktree kept here for a card
another machine finished is removed by the next `/task` run here.

## Refine mode (`refine`) — understand every card before any code

Studies the whole batch and builds nothing. An ordinary card's file is started by `/task` § 3; below, the full path's folder.

A person who asks for **a card's story** gets it by [`user-story.md`](user-story.md), on any card in any list, put on the card. It
moves nothing and approves nothing.

0. **Sync:** `task-briefs.py pull`, then `push --all` (§ *Board comments*).
1. **Read every card in the pick lists and in `waitIn`** as Phase 1 does. A card in `waitIn` that has its answer is updated, and goes
   back to its origin list when nothing is left to settle.
2. **Study each card** ([`study-before-build.md`](study-before-build.md) § 1 to 6, § 2b included). First `task-file.py index`, and
   read every file its `asked-though-written` lines name. Cards on one flow are read together, and each brief names the other.
   **More than four cards:** agents side by side ([`agent-fanout.md`](agent-fanout.md)), two to four cards each, one flow in one
   group. Each gets its keys and origin lists, this step, the study page, the printed policy and a scratch folder of its own (two
   agents reading live data through one file read each other's answer). It writes only its cards' folders and posts, moves and pushes
   nothing. The second readers are fresh agents.
3. **Write** `ops-local/refine/<card-key>/brief.md`, `study.md` and `questions.md`; close what the second reader of the briefs found
   ([`study-before-build-full.md`](study-before-build-full.md) § 6); push the whole batch in one call, so the pre-push hook runs once.
4. **Post only the questions** `questions-check.py <folder> --required` prints under "May be sent"; a non-zero exit posts none. Never
   again one that already waits unanswered on the card: its comment's id goes into `posted:`. A current brief is not written again;
   only a human comment that changes what is asked makes it stale.
5. **A card with open questions** moves to `waitIn`. Any other stays, `awaiting approval` (`approved` under `plan: no`).
6. **One page for the person**, `ops-local/refine/<YYYY-MM-DD>.md`, in their language. Per card: size and why, the brief in three
   lines, its "X is a kind of Y" with the whole inherits table, `Existing`, `Gaps`, `To approve`, what the second reader found. Then:
   our own additions, said to be ours; cards to close; finished work not in the tester's branch; the questions by card, each with its
   nearest sentence; "Answered from the files", one line each with the sentence, so a wrong reading can be corrected; cards that need
   only an OK; cards parked at a gate, with the gate's summary; cards skipped for their members.
   **The chat gets two lists**, one line a card with its link: ready for the OK, and waiting, on whom. Then the page's path, then the
   numbered list of what the person must decide now, each item standing alone. One reply can answer it all.
7. **Record the reply** in each `brief.md` and push once:
   - an answer: what, who (a role), when; also posted on the card (§ *Board comments*);
   - the OK, never posted: `approved by <role> <date> (said OK)`. "Build the ready ones" («ابدأ في اللي جاهز») is that OK for every
     brief the page listed as ready, and for none it listed as waiting. `(answers added no work)` when that is what happened: never
     claim an OK nobody gave;
   - an OK or a gate comes only from the chat, never from a card comment: the plan is not on the card.

   A card now approved with nothing open goes back to its origin list. The business rules files are written by the build's commit.

## The task file — the plan before the code, ticked while it builds

One file per card, on its branch, merged with its code. Shape, stages, resuming and commands: [`task-file.md`](task-file.md).

- **`/task plan <ref>`** writes and pushes the plan (no PR, no board move), prints it in the person's language, and stops.
- **A card whose file exists**, on its branch here or on the remote or on `wip/<branch>`, is not studied or planned again:
  `task-file.py where` says where it stopped, you tell the person, and the build goes on.
- **`## Before production`** is written the moment something is found, never left to the end. An `open` note does not hold the card;
  it holds the release (`task-file.py check <file> --stage=release`).

## Board comments — what goes on the card

The team reads the card, and a tester who reads a plan tests the plan. Three kinds of comment, in the card's language, no signature
line, and nothing else:

1. **Questions**, opening «أسئلة» / «Questions»: numbered, each answerable with a word: today written out («النهارده: …»), an example
   with numbers («مثال: …»), the options with what each changes, the recommended one marked, the nearest sentence and why it is not
   enough («أقرب جملة: …»). Only what `questions-check.py` lets out.
2. **Answer**, opening «إجابة» / «Answer»: one short line per question answered in the chat, `1. <the answer>`. None for a question a
   human answered on the card.
3. **How to test**, opening «طريقة التست» / «How to test»: numbered steps in the product's own screens, what should happen, the case
   that used to break, the data needed; a minute's read, written from the requirement list and never from the diff. At its top, when a
   line was skipped or put off by its answer, «مش في الجولة دي» / "Not in this round", one line each: a partial build tested as whole
   comes back as "not solved".

The plan, approvals, gates, halts, checks, verdicts, commits, branches and PR links go to the person in the chat and to `brief.md`.

**Which comments are `/task`'s own.** They post under the token owner's name. Right after posting, the comment's id goes into
`brief.md`'s `posted:` line, pushed; the briefs are pulled before any comment is read. A comment is `/task`'s when its id is there, when
its first line is exactly «طريقة التست» / «How to test», or, on an old card, when it ends with `— /task` or a `Ref:` line or opens with
a commit SHA. Every other comment is a human's, and requirement text.

**The briefs travel through git:**

```
python3 .claude/scripts/task-briefs.py pull                 # before reading any brief or comment
python3 .claude/scripts/task-briefs.py push --all           # right after the pull
python3 .claude/scripts/task-briefs.py push <card-key>…     # after every write to a brief
python3 .claude/scripts/task-briefs.py path <card-key>      # the main checkout's copy, the only one, from any worktree
```

**A private board's unbuilt plans never reach a public repository:** the script checks before any push. Exit codes:
- **0 with "no remote":** the briefs stay on this machine.
- **1, a conflict:** "pull first": pull, push again. Both sides changed it: merge the `.remote` copy into the file, keeping both sides'
  answers, approvals, gates and posted ids; ask the person about a plan line that differs; delete the copy; push. A card in conflict is
  not built. The other cards were still sent.
- **2, usage or git:** stop and show the message; nothing was written.
- **3, offline or refused:** go on with this machine's copy and say so. When the pre-push hook refuses it, tell the person once.
- **4, sharing not decided:** ask the person once, write `shareBriefs`, push again.

`--no-writeback` refuses refine and drain: no question would reach its owner.

## Add mode (`add <source>`) — turn a plan or a report into cards

Creates cards; the phases below do not run.

1. **Source.** A file read whole (a spec, `ai/roadmap/plan.md`, an audit report, `ai/scenarios/<flow>.md`), or pasted text.
2. **Split** into one card per item that ships alone: a roadmap step, a user story, an audit finding (sites that share one fix are one
   card), a BREAKS case of a scenario sheet. An `untested` case on money, stock, status or permissions is a test card. Leave out what the
   source marks done, refuted, `n-a` or to be checked.
3. **Each card**, in the board's language (read three of its cards first):
   - **title:** what to do, imperative; **description:** why, with the source line and the evidence `file:line`, then what to change. A
     user story is written by [`user-story.md`](user-story.md);
   - **`## Acceptance Criteria`**, one testable line each: the section `/task` reads back;
   - a work-type label from `labelRoutes` and the board's own area labels, never a new one; a priority label only when the source has a
     severity;
   - `After: <card title>` for a dependency; last, `Source: <path>:<line>`.
4. **Duplicates.** Search every list for the same evidence or a near-identical title: skipped, listed as
   `already on the board: <card url>`.
5. **Confirm once:** cards (title, labels, list) and skipped duplicates, then ask; `--yes` skips it. Cards from `/analyze-task` or
   `/expand-task` also show their brief in three lines, and that OK is each one's approval in `brief.md`.
6. **Create** in `addTo`, with the provider's *create* verb. Never in a pick list on your own: a drain would start it unreviewed.
7. **Record.** Under `ai/`, append ` → <card url>` to each source item, so a second run skips it; and one line to `ai/_history.md`:
   `<iso> /task add <source> → <n> cards (<list>), <k> skipped as duplicates`.

## Status mode (`status [--since=7d]`) — where the work stands

Read-only: moves nothing, posts nothing. Printed in the person's language, a minute's read, and written to
`ops-local/status/<YYYY-MM-DD>.md` (ignored by git).

1. **Board:** cards that moved in the window; cards in `start` longer than it, as **stuck**; cards the tester sent back.
2. **PRs** (`gh pr list --state all --search "updated:>=<since>"`): opened, merged, closed; open with a failing check, a conflict, or no
   review for longer than the window.
3. **CI and deploys:** the last run on each `prTo` branch; the deploys (`ai/runtime/deploys.md`, or release tags); every revert or
   hotfix on the release branch.
4. **Numbers from these records only**, `not recorded` where there is none: lead time (start move to merge into the release branch,
   median) · deploys · change failure (deploys followed by a revert or hotfix) · time to restore (median).
5. **Risks, ranked:** a stuck card on money, stock, status or permissions; a red `prTo` branch; a PR in conflict; a card returned twice.

## Phase 1 — Understand (resolve the task)

1. **Provider:** by URL host, prefix (`jira:` `linear:` `trello:` `clickup:` `gh:`) or key shape (`#42` GitHub, `PROJ-123` Jira or
   Linear). `next` or bare: `"provider"` in `task-flow.json`, else the one provider configured in `.mcp.json` or `.env`; two of them:
   ask once.
2. **Credentials from `.env`** before any call (an MCP started without them answers 401), never printed:
   ```bash
   [ -f .env ] && set -a && . ./.env && set +a
   ```
3. **A working channel.** The MCP when a cheap auth call passes; missing, 401 or unhealthy: the provider's REST API with the same
   credentials, for reading and write-back, said in the summary (ClickUp: REST first). Halt only when neither works: "Provider `<x>`
   not configured: add its creds to `.env` and run `/setup-project` (or `detect-mcp.sh --apply`)." A card not found: the provider's
   error word for word.
4. **Fetch into the TaskSpec** of `task-providers.md`, every comment included. Trello sends no comments with the card:
   `/cards/<id>/actions?filter=commentCard`.
5. **Comments are requirements**, read after `task-briefs.py pull` and `push --all`, which tell `/task`'s own from a human's. The newest
   human statement wins over the description and older comments, and the brief names the conflict. A question nobody answered joins the
   brief's.
6. **Study, brief, approval, before the start-move.** [`study-before-build.md`](study-before-build.md) § 0 to 7, with Phase 3's reads
   inside it. Written and pushed before anyone approves. A current brief is not studied again. No assumption fills a gap.
   - Approved with nothing open: go on. Otherwise a single card posts its questions, prints the brief and waits for the answers and,
     under `plan: approve`, the OK; in a drain it waits in `waitIn` and the next card is taken.
   - **A Bug card whose behaviour is a recorded rule** is not sent to `/fix-bug`: quote the rule and ask, keep it or change it? *Keep:*
     the card moves to `review` with no code. *Change:* `/add-feature`, whatever the labels say, with the rule change in the brief.

## Phase 2 — Organize (decompose)

The order on the full path:

```
1. RESOLVE, INGEST, STUDY, APPROVE   Phases 1 and 3
2. INSTALL   every piece that writes or checks the record is current, else stop (Phase 4)
3. MARK      move the card to `start`, before the branch (not under --no-writeback or `/task plan`)
4. BRANCH    cut branch and worktree; a parked card reuses its worktree, a `fixLists` card its branch (brief.md's `branch:`; no brief
             here: `gh pr list --state all --search "<card-url> in:body"`). Write `branch:` and push the brief
5. PLAN      the task file, committed alone by `task-file.py plan-commit`; `/task plan` stops here
6. EXECUTE   `test-level.py set <level>`; the last build's record moved, `dispatched: <time> <head sha>` appended to brief.md; the
             dispatch (Phase 4)
7. VERIFY    Phase 6, every check, before any finish move
8. CLOSE     push, PRs (their links and dates in brief.md's `pr:` line), the tester comment, the report, the move to review
```

A returned card whose PR is still open: its title and body are rewritten to what is built now (`gh pr edit`), then
`pr text: <date>` in `brief.md`.

## Phase 3 — Retrieve (ingest context)

Inside the study, before the brief, so their questions join its one list. [`phase-3-always-reads.md`](phase-3-always-reads.md), then:
- **Attachments** go to `.claude/tasks/<provider>-<key>/`, kept out of git (`git check-ignore -q .claude/tasks/`, else add it to
  `.gitignore`). An error screenshot is the repro, another image the design; documents are the spec, read whole.
- **Google Drive links:** `https://drive.google.com/uc?export=download&id=<id>`. An HTML sign-in page means it is not shared: name it in
  the report, go on, never ask for Google credentials.
- **Linked cards:** their titles only.
- **Does the card overturn an earlier decision?** Say its rule in one sentence and search the tests and `ai/decisions/` for its nouns. One
  that asserts the opposite is a question naming the line: "the card says X; `<spec file>:<line>` pins Y; which holds?". None:
  `Prior decisions: none contradicted`.
- **Has a PR target already changed these files?** For each `prTo` branch other than `branchFrom`:
  `git log <branchFrom>..origin/<target> -- <files>`, and read the target's version of each. A rule that lives only there and that the card
  must respect is named in the brief. None: `Target-only changes: none`.

## Phase 4 — Generate (execute the work)

**Only the full path is dispatched.** Every other card is built by its session from `commands/task.md`.

- **The route**, in this order: `--to=<command>`; a card that changes a recorded rule → `/add-feature`; a `fixLists` card → `/fix-bug`; the
  first `labelRoutes` match; else the command `/do --route-only <description>` names, dispatched directly and never through `/do`. It must
  be one that keeps a run record: `/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize`. Any other route, or an ask that spans
  two commands, stops the card with the route named. An endpoint and its screen are one `/add-feature`.
- **A level-D command** in `--to=` (`disable-model-invocation: true`: deploy, rollback, provisioning, mutating migrations, `/delegate`,
  `/setup-project*`) is never dispatched: print `/<command> <description>` for the person to type, and end with no write-back.
- **`--prompt-only`** prints this block and ends: nothing is dispatched or written back.
  ```
  # Task: <title>  (<provider>:<key> · <priority>)
  ## Context
  <synthesized description>
  ## Acceptance criteria
  - [ ] <each AC>            (or: "none stated — verify title intent")
  ## Subtasks
  - <each subtask>           (omit section if none)
  ## Attachments (downloaded)
  - <name> → <localPath>     (omit section if none)
  ## Suggested command
  /<routed-or-`--to`-command> <one-line synthesized description>
  ```
- **A stale install stops the card before the start-move.** Each must hold in the project (or a plugin of the same pack):
  1. `.claude/commands/add-feature.md` carries `pack: delivery`, and `plan-critic` is installed;
  2. the routed command cites [`card-run-record.md`](card-run-record.md);
  3. `code-reviewer`, `test-reviewer` and every area reviewer the card may need carry `refract/findings/v1`
     (`grep -q 'refract/findings/v1' .claude/agents/<agent>.md`); without it nothing is stamped and the card is refused after the build;
  4. `python3 .claude/scripts/requirements-check.py --version` prints `requirements-check record 12` or later (an older copy drops flags it
     does not know, and passes), with `refract_records.py` beside it;
  5. `"multiTenant": true` comes with `areaPaths.tenant`.

  Missing: `Stale install: <what> — run /setup-project --refresh.`, one line each, and stop: nothing moved, nothing built. The reviewer of
  an area the brief reaches that is not installed is named to the person before the build: the card will not close without it.
- **The dispatch of a full-path card is the Skill tool, and it is a hard step.**
  `Skill("<command>", "<description> card=<key> brief=approved record=<folder> plan=<task file> --test=<level> …")`, with `drain=1` in a drain,
  `--resume=<run-id>` for a parked `/add-feature` or `/fix-bug`, `resume=1` for another command that goes on. `record=` is
  `ops-local/refine/<card-key>/` of the main checkout, never committed. **Building a dispatched card in this session is refused:** `/task`
  edits no product source, by itself or through an agent it briefs; it writes the task file, `brief.md`, the board and the record lines
  `card-run-record.md` § 1 gives it. The Skill tool cannot run the command: the card stops with that reason.
- **The description** holds the title, description, comments, criteria, subtasks and attachment findings, their intent word for word, the
  newer comment over the older text, and the labels (`Labels: Bug, Database`). It opens with the task file's plan and these lines:

  > This plan is approved; do not study or ask again. Build its steps in order: build a step, run its check, commit its code, then
  > `task-file.py tick <file> <n> --proof …`. What a customer would meet and the person has to settle before a release
  > goes into the file's `## Before production` the moment you find it, as a note or, at the end, `None: <why>` (`task-file.md`).
  > Under `/task`: the review rule of `card-run-record.md` § 5 and the design read of § 6 apply; write the run record into `record=` as you
  > go, with the `dispatch` from brief.md.

  A command's own reviewer tables add to that floor.
- **A decision card the command raises** is picked as `askPolicy` says (`decide-before-change.md` § 8). A technical one is
  held out and returned as `NEEDS_INPUT` (§ Parking) only under `technical: ask`; a business one, or one of `ask-policy.md` § 6, always is.
- **When it returns with code uncommitted**, resume it to commit and review that code: a commit after the last `review` stage fails the
  close, so `/task` never commits product code itself. Then write the task file's `What happened` and `What we learned`, close it
  (Phase 6), commit it by name and push.

### If the run halts after the card was marked

The board already says In Progress, and other people watch it. On any halt before the finish-move:
1. Move the card back to the list it came from, **unless code was committed**: then leave it, since the branch does carry work.
2. Tell the person where the card sits, what stopped it, and what exists here (branch, commits, files); the same in `brief.md`, nothing on
   the card.
3. The move fails: Phase 5's steps for a failed write-back.

## Phase 5 — Update (write back to the source)

Skipped under `--no-writeback` and `--prompt-only`.

- **On start:** `statusFlow.start`, the moment work begins, from whichever list: a new, parked or returned card, or a session woken with
  findings.
- **On finish, only after Phase 6:** the tester comment (§ *Board comments*), its id into `posted:`; finished checklist items and sub-issues
  ticked. Then the move to `review`.
- **To `done` only when all hold:** `done` is not `null`, no `--review-only`, every criterion met, and `gate-check.py --local` ended
  `verdict: PASS` for the committed change. `UNVERIFIED`, or no gate script: `review`, said in the report. `FAIL`, a failing G0 in any mode,
  or a failing closure check: the card moves nowhere, the open lines go to the person, and the command is resumed to fix the cause.
- **A question that appears during the build** stops the finish: a questions comment, the card to `waitIn` (or left In Progress with the
  branch pushed), **never to review**. Nothing is built on «افترضت».
- **A failed write-back never loses the work.** One retry at most. Then print the exact comment body that failed, and the exact command to
  post it and to move the card by hand (the MCP call, or a `curl` that names the `.env` variables), and still write the audit line.
- **The audit line**, in `ai/_history.md` (created with `# Task history` when absent):
  `<iso> /task <provider>:<key> → /<routed-command> → <review|done>`, then what applies: ` branch=<branch>` · ` pr=FAILED(<reason>)` ·
  ` writeback=FAILED(<reason>)` · ` gate=none` · ` tests=<level>:<PASS|FAIL|none>`.

## Phase 6 — Validate (verify against the card)

Before the finish. Any line that fails stops the card there, and its output goes to the person. A command's own "COMPLETE" is a claim; an
exit code is evidence.

1. **The second reader** gets the prompt of [`second-reader-build.md`](second-reader-build.md) word for word, never a narrower one, and
   never the task file or the builder's account (`card-run-record.md` § 7). The routed command fixes what it finds, never `/task`; each
   finding closes `fixed <sha>`, `decided — <reason>` or `asked — <where>`.
2. **The requirement list closes the card** (`study-before-build.md` § 6). The builder ticks each line and the second reader checks it:
   `built` (`file:line` and the test that holds it), `question` with its answer, or `skipped` (approved by a role or a name, with the date).
   A small card (`requirements: steps`) closes on its brief's `Steps`.
3. **A skip is said, not noted.** "Not done", "left out" or "already covered by X" from any agent or lane goes on the list, and to the
   person, the moment it is read. A reading that drops a step the spec names is a question for the spec's owner.
4. **Every rule the diff overturns is on the list.** Each changed expectation (`git diff <branchFrom>... -- '*.spec.*' '*.test.*'`) maps to
   a requirement line or a brief decision; one that maps to neither is a question. An expectation about something the card does not name
   is compared with `<branchFrom>`: what the base does there stays.
5. **Tests** at the level named and no more (`test-level.py run`; under `once` the card's own checks). `gate-check.py --local` once the change
   is committed, when the project has it.
6. **The run record holds** ([`card-run-record.md`](card-run-record.md) § 8). Run `git fetch`, then from the main checkout, never from the
   card's worktree, whose copy the builder can edit, and on the machine where the reviewers ran:
   `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>` exits 0 (`--required` when the
   brief says `requirements: list`). `<base>` is `git merge-base HEAD <branchFrom>`. A project with its own closure check runs that for the
   list, and this one with `--record-only` beside it.
7. **The task file closes:** `task-file.py record` copies the list's Actions, Gaps and What already exists into it, then under
   `report: end` `task-file.py report <task file> --record=<record folder>`, then
   `python3 .claude/scripts/task-file.py check <task file> --stage=close --record=<record folder>`.
8. **A changed business rule** is in `ai/business-rules.md` and its history, in the build's commit (`study-before-build.md` § 8).

`card-record-gate.sh` runs the record, list and task-file checks again before `gh pr create` and before the move to review, within 240 s
(`REFRACT_CARD_GATE_TIMEOUT`, at most 280); a check it cannot finish refuses too.

**The end is told to the person, in their language:** what was done, what we met, what differs from the plan and why, each criterion ✓ or
✗ as it really is, and what is needed from them.
**Every `open` note under `## Before production` is asked there, whole**, and the answer written on its row at once. Then the run's own
decisions, to approve or send back by number ([`ask-policy.md`](ask-policy.md) § 5), and the parked questions. A card closed with no such
message is not finished.

## Phase 7 — Improve (feed the loop)

Lessons go into the task file's `What we learned`; `task-file.py index` gathers them.

## Hard rules

- **Never merges, never deletes a card.** Write-back moves a card forward, returns it on a halt, or comments.
- **The full test run only when named.** No level, red stage or missing command turns into `full`.
- **Secrets stay in `.env`**: never printed, echoed or put in a comment.
- **An empty card** (no description, no criteria, a vague title) gets questions and waits; it is never guessed.
- **A routed command that halts** at its own gate is shown to the person with both routes; never forced, never built here instead.

## Flags

| Flag | Effect |
|---|---|
| `--drain` · `--max=N` | with `next`: work the pick lists; at most N cards built (5). § *Drain mode* |
| `--here` · «هنا» / `--sessions` · «كل كارت في سيشن» | build the cards of this call in this session / in a session each |
| `--from=<list>[,<list>]` · «من <list> بس» | only these lists, for this call. § *Board flow* |
| `--prompt-only` | print the prompt block and stop. § *Phase 4* |
| `--to=<command>` | dispatch to this command instead of the route |
| `--no-writeback` | build, and leave the board alone; the brief is approved in the session. Refused with `refine` and `--drain` |
| `--review-only` | never past the review state |
| `--test=<level>` · `--no-comment` | § *Words after the ref* |
| `--ask` · "ask me" | this call asks more than `askPolicy` does; nothing asks less |
| `--yes` | with `add`: skip the one confirmation |
