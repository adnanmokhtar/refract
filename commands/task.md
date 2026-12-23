---
description: Execute ONE tracker item end to end, close it against its requirement list, and write its status back. Trigger only when the input IS a task reference — a Trello, Jira, Linear or GitHub URL, an issue key such as PROJ-123, or 'next' — as in 'do this card' or 'grab the next ticket and start'. 'next --drain' works the pick lists until empty, a session per card; 'add <file>' files new cards. Not when the change is already known — call /add-feature or /fix-bug directly.
compatibility: Requires a task-provider MCP in .mcp.json OR that provider's credentials in .env. A healthy MCP is used first; on 401 or a missing MCP it falls back to the provider's REST API over the .env creds, and it halts only when neither exists. Several providers configured plus an ambiguous ref costs one question. Write-back only moves a card forward or comments — it never deletes or downgrades.
kind: command
pack: orchestration
version: 1.19.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Skill, Task]
---

# /task <ref> | plan <ref> | refine | add <source> | status [--since=7d] [--drain [--max=N]] [--here | --sessions] [--from=<list>[,<list>]] [--prompt-only] [--to=<command>] [--no-writeback] [--review-only] [--ask] [test word] [«من غير كومنت»]

Pull ONE task from your project-management tool and do it. `<ref>` is a card/issue
**URL**, a **key** (`PROJ-123`, `#42`, `trello:<id>`), or **`next`** (the top card of the
repo's pick lists — § *Board flow* — else the top unstarted item assigned to you). Works the same whether the work lives in Trello, Jira, Linear,
or GitHub Issues — the provider is resolved from the ref and the MCP configured in this
repo. A small or medium card is built here by the recipe of its path; a large one is delegated to the
routed command with the Skill tool (Phase 4). This command owns the **task lifecycle**:
fetch → study → plan → build step by step → write status back, with one file in the project
that keeps the plan, the ticked steps and what happened (§ *The task file*).

## When to use / NOT to use
- USE: "do this card" with a link/key; "grab the next ticket and start"; turning an issue's description + attached spec/screenshot into a working change with the card updated. `/task plan <ref>` writes the card's plan into the project and stops for the person to read it.
- USE: working the queue — `/task next --drain` takes every card in the pick lists, each in a session of its own (§ *Drain mode*); with `--here`, one after another in this one.
- USE: understanding the batch before any code — `/task refine` studies every card in the pick lists, shows you each one's plain brief, posts only the questions on the cards, and builds nothing (§ *Refine mode*).
- USE: filling the board — `/task add <source>` turns a plan, a spec, an audit report or a scenario sheet into new cards (§ *Add mode*). It does no code work.
- NOT: bulk-porting a whole board in one shot (all cards in one change, or cards outside the pick lists). NOT: when you already know the exact code change and the ticket is just noise — call the specialist command (`/add-feature`, `/fix-bug`) directly.

> **Specialist, not a wrapper.** Its value is provider-neutral task→spec translation
> (checklist→worklist, attachment classification, acceptance-criteria extraction) plus
> the **write-back lifecycle**, and the path a card takes by its size ([`card-paths.md`](../templates/snippets/card-paths.md)). A large card's code is the routed command's (`/do --route-only` names it when no label does). The provider field
> maps + status verbs live in [`templates/integrations/task-providers.md`](../templates/integrations/task-providers.md).

**Applies phases: 1–7** (Build/Fix command; Phase 4 = the card's path, or the routed specialist).

> **Closing a card — what Phase 6 checks before any finish move**, one card being one run of its
> routed command:
> 1. every line of the requirement list ticked `built` (`file:line` + test), `question` with its
>    answer, or `skipped` with who approved it (a role or a name) — ticked by the builder, checked by the second reader, given the
>    fixed prompt of [`second-reader-build.md`](../templates/snippets/second-reader-build.md);
> 2. every "not done" an agent or lane wrote said to the person in that turn, never left in a PR
>    body or a notes file;
> 3. every test expectation the diff changed mapped to a requirement line or a brief decision;
> 4. the project's closure check, else `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree> [--required]`, passing,
>    and the task file closed (`task-file.py check <file> --stage=close --record=<record folder>`),
>    which under `askPolicy` `report: end` also refuses a decision the run made and did not list;
> 5. the tester's steps written from the list, with its «مش في الجولة دي» block for the lines
>    skipped or deferred by an answer;
> 6. the run record the routed command wrote in the record folder
>    ([`card-run-record.md`](../templates/snippets/card-run-record.md)): `run.json` with every stage
>    its tier requires, `design.md` read by `plan-critic` before code above trivial, and `review.md`
>    with every reviewer of the one review rule (§ 5 there) and every finding `fixed`, `decided` or
>    `asked`, the record of the latest dispatch — `python3 .claude/scripts/requirements-check.py
>    <record folder> --diff=<base> --worktree=<card worktree>` exits 0 (in its record-only
>    mode beside a project's own closure check). A card built outside its path's recipe, or by an agent briefed by hand, has no record and
>    does not close; nor does one that took a lighter path than its real diff earned.
>
> A small card (brief header `requirements: steps`) closes on its brief's `Steps` the same way; a
> card whose header says `list` runs the check with `--required`.

## Board flow (`.claude/task-flow.json`, optional, tracked)

A team's board has its own vocabulary — which lists are approved work, which list QA watches,
whether an agent may ever reach Done. One tracked file per repo states it, so a teammate's run
reads the same flow:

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

- **`pickFrom`** — the lists/states `next` takes from, **in priority order**: the first list with
  a card wins, top card of that list first. A card in any other list is never picked by `next`
  (Backlog-style lists hold work nobody approved yet). An explicit URL/key still runs any card.
  **`--from=<list>[,<list>]`** narrows one call (`next`, `--drain`, `refine`) to the lists the
  person names, in the order named — «من Fixing بس» / "only Fixing" in the request means the same.
  The names match the board's lists case-insensitively; a name that matches none halts before any
  read and prints the lists that exist. A named list outside `pickFrom` is taken because the person
  named it, and the run's first line says so (`from: Backlog — not a pick list, taken on your
  word`). The rest of the flow is unchanged: a card from a `fixLists` list is still a fix, only an
  approved brief is built, and `waitIn` is read only for cards whose origin is a named list.
- **`priorityLabels`** — labels that jump the queue, highest first, matched case-insensitively. On a provider with a native priority field (ClickUp, Jira, Linear) its value counts as a label: `["urgent", "high"]`.
  `next` reads every pick list and takes a card carrying the first label before any card carrying
  the second, and those before an unlabelled one — whichever pick list it sits in. Within one
  rank the `pickFrom` order and then the card's position decide. Absent or empty → list order and
  position only.
- **`onlyMembers`** — whose cards `next`, `--drain` and `refine` may take. `"me"` is the account
  the provider token belongs to, asked of the provider once per run, never a name typed in the
  file, and compared by id, never by display name: Trello `idMembers[]` against
  `GET /1/members/me` `id`; Jira `assignee.accountId` against `GET /rest/api/3/myself` `accountId`;
  Linear `assignee.id` against `viewer.id`; GitHub `assignees[].login` against `GET /user` `login`;
  ClickUp `assignees[].id` against `GET /user` `user.id` (`task-providers.md`). A list in the file
  is taken as written, in the same id form. Applied to
  every card read from a pick list or `waitIn`, before `priorityLabels` rank them: a card whose
  members are not exactly that account — no member, another person, or that account and another —
  is skipped, and every skipped card is listed in the run's report as `skipped (members): <card> —
  <its members>`, never dropped in silence. The rule is applied by a script, never by reading:
  `python3 .claude/scripts/task-briefs.py members --me=<the token's id>` (or `--only=<ids>` for a
  written list), the cards as JSON on stdin (`key`, `members`), prints `take <key>` or
  `skip <key> — <members>` for each. A card whose members cannot be read is skipped the same
  way. An explicit URL or key still runs any card, on the person's word, and the run's first line
  says whose it is. Absent → every card in the pick lists, as before.
- **`fixLists`** — pick lists QA sends cards back to. A card taken from one is executed as a
  fix: the tester's latest comment is the bug repro, and it dispatches to `/fix-bug` whatever its
  labels say. It needs no new approval when the tester's comment reports the approved brief not
  met. A comment that asks for something the brief did not cover is a change: re-brief and approve.
  A card whose approved brief changes a recorded rule goes to `/add-feature` even from a fix list
  (Phase 4 routing order).
- **`labelRoutes`** — work-type labels → the command that does that kind of work, **in priority
  order**: the first entry whose label is on the card wins (Bug + UI/UX → `/fix-bug`). Labels
  matched case-insensitively. Labels with no entry (area labels: API, Database, DevOps, …) never
  pick the command; they ride along in the description as context. No matching label →
  `/do --route-only` names the command from the text (Phase 4). A target command that does not exist in
  this repo → the same route, said in the echo.
- **`waitIn`** — the list a card waits in while its brief has open questions (§ *Refine mode*).
  Absent → the card stays where it is, with its questions comment on it.
  The card's origin list is recorded in its `brief.md` header, so it can go back there.
- **`shareBriefs`** — `true` / `false`: whether the card briefs travel on the project's
  `task-briefs` branch (§ *Board comments*). Absent → on GitHub, shared unless the repository is
  public; elsewhere the person is asked once and the answer is written here.
- **`sessionPerCard`** — `true` / `false`: whether a call that builds more than one card opens a
  session for each (§ *Drain mode*). Absent → `true`. `--here` and `--sessions` decide one call.
- **`sessions`** — how many of those sessions run side by side. Absent → 2.
- **`taskFile`** — where each card's task file lives, `<key>` for the card key; absent →
  `ai/tasks/<key>.md` (§ *The task file*).
- **`actions` / `recordKinds`** — every action the product has on the records cards change
  (`["create", "edit a field", "copy", "return", "cancel and reopen", "import", "API"]`) and every
  kind of record they meet (`["own order", "partner's order"]`). The requirement list's `Actions`
  table answers for each: a row or column, or a `Left out:` / `Kinds not touched:` line with its
  reason (`study-before-build.md` § 6); `requirements-check.py` refuses a list that forgets one.
  Absent → the table is checked only for what it holds.
- **`closureCheck`** — the command that closes a card in this project, run with the card's key in
  place of `<key>` and the card's worktree in place of `<worktree>`
  (`"node scripts/my-closure.mjs <key> --branch <worktree>"`). It runs in the main checkout, so a check
  that reads the code or the task file needs `<worktree>`. Neither is wrapped in quotes: each is filled in already
  quoted for the shell. Absent → a `.claude/scripts/card-closure-check.*`
  the project ships, else `requirements-check.py` (Phase 6).
- **`studyCheck`** — the same, run when the study ends, for a project whose list has its own shape: it
  reads the list before anything is built, so what only the build can close is allowed. Absent →
  `requirements-check.py <list> --study`.
- **`askPolicy`** — when a run stops to ask the person, for every command a card goes through:
  `technical` (`decide` | `ask`), `business` (`ask` | `decide-and-report`), `plan` (`approve`: a
  card is built only after a person approved its brief | `no`: a brief with no open question is
  built at once), `midRun` (`park` | `ask`), `report` (`end` | `none`) and `tierGates` (`human` |
  `brief`: at `/add-feature` T3 the approved brief and plan-critic stand in for H1 and H2, listed as a
  `gate` decision; H3 and H4 stay human). Its meaning, its
  defaults and the one end-of-run list of the run's own decisions are
  [`ask-policy.md`](../templates/snippets/ask-policy.md); `task-file.py policy` prints the one in
  force. The older **`planApproval`** still reads (`person` = `plan: approve`, `none` = `plan: no`).
  A brief with an open question is never built, whatever this says.
- **`addTo`** — the list `add` creates cards in (§ *Add mode*). Absent → the board's first list
  outside `pickFrom`. Never a pick list unless the person names one in the call.
- **`reviewListId`** (optional) — the tracker's id of the `review` list (Trello: `GET
  /1/boards/<board>/lists`). `card-record-gate.sh` refuses a move to that list, by MCP (`idList` /
  `listId`) or by REST from Bash (`…/1/cards/<id>?idList=<it>`, `…/1/cards/<id>/idList?value=<it>`),
  while the card's run record does not hold; a move by status name (`status` / `transition` = the
  `review` name) needs no id. Without it a list-id move is not gated — a hook cannot ask the board.
- **`start` / `review` / `done`** — the `statusFlow` names, matched case-insensitively. **`done:
  null`** means the run never moves past `review`: release lists and Done belong to the humans who
  ship. A name that matches no list on the board → halt before the start-move and name the lists
  that exist.
- **`git`** — where each card's work lives. Absent → commit where the session stands, under the
  project's own git rules. Present:
  - **`branchFrom`** — every card gets a fresh branch cut from this ref, fetched first. In a
    drain, card 2 never stacks on card 1.
  - **`branch`** — its name. `<type>` is the Conventional Commits type of the change (`fix` from
    `/fix-bug`, `feat` from `/add-feature`, `refactor`, `perf`, …); `<slug>` is a short
    lowercase ASCII slug of the card title.
  - **`worktree`** — cut it in its own worktree at this path (`git worktree add -b <branch> <dir>
    <branchFrom>`), so the shared checkout stays on its branch for other sessions. All of Phase
    4–6 runs there. Once the branch is pushed, the worktree is removed; the branch keeps every
    commit. Two are kept: a parked card's until the card resumes, and that of a card in a session of its
    own (§ *Each card in its own full session*) until the dispatcher has read it there. Absent → `git switch -c` in place.
    The ignored files its tests need are named once, as `envFiles` in `.claude/testing.json`;
    `test-level.py set <level>`, run in the new worktree, copies them from the main checkout.
  - **`prTo`** — after Phase 6, push the branch and open one PR into each target, in order.
    `/task` opens PRs and never merges one: merging belongs to whoever releases, who types
    `/merge-to` to check the PRs together before they land. The PR body is the card link and,
    the card's task file (§ *The task file*).
  - **A target other than `branchFrom` holds `branchFrom` first.** Before a card's branch merges
    into such a target (an integration branch such as `staging`), `git rev-list --count
    origin/<target>..origin/<branchFrom>` must be 0. Above 0, `merge/<branchFrom>-into-<target>`
    is cut from the target, takes `git merge origin/<branchFrom>`, is resolved as below and merged
    first; the person's word to merge the card covers this step. The card's branch then merges as
    it is, bringing only its own commits. **Never cherry-pick a card onto a target:** the copy
    leaves the original commits outside it, so the target never holds `branchFrom` and the gap
    grows with every card. A target that accepts only squash merges cannot hold `branchFrom`'s
    commits: the person is told once, and this step is skipped (`/merge-to` Phase 2).
  - **`conflictBranch`** — a branch that does not merge cleanly into a target is never fixed on
    the branch itself, because the target's history would then ride into its other PRs. Cut this
    branch from the target once it holds `branchFrom` (above; while `merge/<branchFrom>-into-<target>`
    is not merged yet, from that branch), `git merge origin/<branch>` into it,
    resolve there, push it, and open the target's PR from it instead; the card's own PR into that
    target is closed as replaced.
    Resolve file by file, reading both sides of each hunk. Never resolve with one generic text rule
    across files (take ours, take theirs, one search-and-replace). After resolving, run the specs
    of every resolved file and the rules a merge breaks without a conflict marker: every locale
    file still has the same keys, and the migrations still run in order. Use the project's own
    checks for these where it has them, and check by hand where it has none. Static checks alone
    (lint, types) do not prove a resolution. A guard that fails only because of how the commits
    arrived (an order read from commit dates) goes to the person with its fix; it is never edited
    to fit, nor worked around by a cherry-pick.

  A push or PR that is refused (hook, auth, network) is handled like a failed write-back: print
  the exact `git push` / `gh pr create` lines, carry on to the finish with the branch name in the
  person's report, and add `pr=FAILED(<reason>)` to the audit line. Rules the project's `CLAUDE.md`
  states on top of this block (who may push `main`) still
  apply; where the two disagree, name it in the echo and follow `CLAUDE.md`.
- **File absent** → the adapter defaults in the provider reference (Trello `next` = leftmost
  list; start/review/done resolved by name). A key absent from a file that exists takes the same
  default.

## Words after the ref — test level and comments

One word at the end of the call covers every card in it, a drain included. They are read by
`python3 .claude/scripts/test-level.py words <the arguments>` (the global
`~/.claude/scripts/test-level.py` where the project has no copy), which returns the level, the
comment switch and the arguments without them:

- **Test level** — nothing said = testing.json's `default`, else `stage2`; «جاهز» / `ready`; «من
  غير تيست» / `no-test`; «تيست كامل» / `full`. What each runs, and where the commands come from
  (`.claude/testing.json`), is [`templates/snippets/test-level.md`](../templates/snippets/test-level.md).
  `/task` echoes it with the resolved spec, passes it to the routed command as `--test=<level>`,
  sets it in the card's worktree before the dispatch and clears it after. Every level still writes
  the tests the routed command requires.
- **A batch is tested once, or card by card.** «مرة واحدة» · «التيست في الاخر» · `--test=once`
  (read by `/task` before `test-level.py`, which does not know it): each card is dispatched at
  `no-test`, and `/task` runs the card's own checks before the push, and nothing wider: the tests
  that prove its change, red then green; the test files it changed; one type check of each package it
  touched; lint, format and the secrets scan on its own files; the project's rules that read the whole
  tree (a count of files, a list, a ceiling), which no name ties to the file that breaks them (`testing.json` `card` where the project
  has that one command; run when the code is whole and once after the fixes, never after each edit:
  `card-paths.md` § 7, with the minutes each phase is given). What stays out, for the one test of the
  batch: every test that only imports or reaches a changed file, and end-to-end tests beyond the card's own. A shared file (a translation, a common component, the wiring)
  reaches everything, which is why its reach is no reason to run it. Its PRs open, and the batch is tested once,
  on the integration branch after the person's word merges it there (`/merge-to`'s combined test,
  or the project's own release test of that branch). What that test finds is fixed where
  `/merge-to` § *Where a fix goes* says: a card's defect on the card's own branch, so its PR into
  every target carries the fix.
  - **More than one card → `once`, without asking**, in a project whose `git.prTo` has an integration
    target. One test of the joined cards costs one run and is the only one that sees two cards break
    each other; ten separate runs repeat the same work ten times and miss that. The run's first line
    says it. A test word in the call wins, «كل كارت لوحده» / `--test=stage2` tests each card, and a card
    that ships ahead of the batch is tested alone before it does. After the joined test, a defect is
    fixed in its own card's PR, never in a new one, and only what failed and what the fix reaches runs
    again.
  - What the project's rules reserve for the person's word before a merge (a migration, a sign-in
    change) still waits for it, whichever mode.
- **«من غير كومنت» / `--no-comment`** — no tester comment on the card and no comment on the PR; the
  PR body is the card link alone. Status moves still happen, and the questions and answer comments
  are still posted (§ *Board comments*). Default: comments on, as below.
- **Nothing about local testing reaches the card or the PR**, at any level: what ran on this
  machine goes in the run's report to the person — one line per card, `<key> — tests: stage 2 —
  PASS` — and in the audit line.
- A red stage stops that card (§ *If the run halts after the card was marked*); its PR is never
  opened. Under `ready`, the ready mark goes on the tested commit (a GitHub commit status, never a
  PR label: a label would stay on the PR through later, untested pushes), in this order — a push to
  a PR that is ready for review starts CI before any mark can land: an already-open PR of this card
  (a `fixLists` card returning) becomes a draft (`gh pr ready <n> --undo`) → push → `test-level.py
  mark` → open the PRs, or `gh pr ready <n>`. A failed push or a refused mark still ends with the PR
  ready; CI then runs stage 1 itself.
- No `testing.json` → the level is echoed as not configured and changes nothing; the comment word
  still applies.

## Drain mode (`next --drain`, several refs, a refined batch)

Runs the full Phase 1–7 lifecycle once per card, re-reading the pick lists before each card (a
human may have moved one meanwhile).

**A call that builds more than one card opens a session for each** (§ *Each card in its own full
session*, below): `next --drain`, several refs in one call, or the build of what § *Refine mode*
approved. This session understands, opens, checks and reports, and builds nothing. A single ref is
built in the session it is typed in. A card's own session builds its one card there and opens none,
whatever other keys its prompt names. The cards
of such a call are built here, one after another, only when:
- the call says `--here` («هنا», "in this session");
- `.claude/task-flow.json` says `"sessionPerCard": false` and the call has no `--sessions`;
- `claude --bg` is missing (`claude --help` does not list it).

The run's first line says which it is, and why when it is here: `5 cards: a session each, 2 at a
time` or `5 cards: here, one after another (no claude --bg on this machine)`.

**Only approved briefs are built.** A card is built only when its `brief.md` status is `approved`
with no open question (§ *Refine mode*). Any other card is briefed and the drain goes on: a brief
with questions gets them posted on the card and moves to `waitIn`; a brief with none waits for the
person's OK under `askPolicy` `plan: approve`, which the drain's summary asks for, and is built
under `plan: no`. `/task refine` first, answered once, is the fast
path.

**A card is seen once per drain.** The drain keeps the keys of the cards it has already taken,
whether built, briefed or skipped, and never takes one of them again in the same run. `next` takes
the top card the drain has not seen yet.

**Built here, one card is closed — committed, written back, audited — before the next is fetched.**
A drain stops, here or in sessions, when:
- no unseen card is left in the pick lists → print the per-card summary and end. It takes the
  chat form of § *Refine mode* step 6, in the person's language: the cards built (with their PR
  links) and the cards waiting (on whose answer), one line each, then the numbered list of what
  the person must decide now (migrations and new copy to approve by name, looks to see, the
  merge and test words, and every `open` note of every card, whole: § *The task file*,
  `## Before production`);
- **any card halts** (§ *If the run halts after the card was marked*) → stop the whole drain: no
  other card is started, and a session already open goes on to its end;
- `--max=N` cards were **built** (default **5**). Briefed or skipped cards do not count. A long
  unattended run compounds one bad routing.

**Under `/task`, the approved brief is the person's consent** (single card or drain, one rule):
- **Above trivial, `@plan-critic` reads the technical design before any code** (`design.md` in the
  record folder, [`card-run-record.md`](../templates/snippets/card-run-record.md) § 6), whatever
  the routed command.
- **T1 and T2:** `/add-feature`'s H2 is taken by `@plan-critic`, as under `--yes`, since the person
  approved what will be built.
- **T3:** `@plan-critic` reads first; H1 and H2 stay human. A single card in a session waits for
  them there.

**Parking.** A card that stops mid-build is parked, in every `/task` run, a single card or a
drain. It stops at a T3 gate, or on a question that appears during the build (`NEEDS_INPUT`, from
`/add-feature` or `/fix-bug`), or on decision cards a routed command raised itself (`NEEDS_INPUT`
from any routed command — `/optimize`, `/audit`, `/polish`, `/upgrade-dep`, `/design-system`, a pack fixer —
after it finished everything that needed no card; `decide-before-change.md` § 8). A question holds
out only the piece of work its answer changes, the work that depends on it included: the routed
command builds the rest first, as it does around a decision card, and the resumed run builds that
piece alone. Under `askPolicy` `midRun: ask` a single-card session asks the person there first,
and the card is parked when no answer comes; under `midRun: park`, and at once inside a drain
(`drain=1`), it is parked without a prompt, and the question is in the run's end report
([`ask-policy.md`](../templates/snippets/ask-policy.md) § 3, § 5):
1. **Keep the worktree.** It is not removed, so the run folder, the baseline
   (`.claude/baselines/<sha>/`), the holdouts and the red-run log stay where the run left them.
   Commit the code so far as a local WIP commit, without `ai/runs/`. Push it **only** to
   `wip/<branch>` (`git push origin HEAD:refs/heads/wip/<branch>`), never to the card's branch, so
   the card's branch and its open PRs keep their last good state.
2. A question or a decision card goes on the card as a questions comment (§ *Board comments*):
   each question with its options in plain words. A decision card's evidence, costs and
   recommendation, and a gate's summary, go to the person only: in the chat and in `brief.md`.
3. Set `brief.md`'s status to `parked at <gate|question|decision>`, with `run:` (when the command has a run id) and `worktree:` in its header (study-before-build § 0), and push it (`task-briefs.py push <card-key>`); the task file says `State: parked`, committed with the WIP. Move the card to `waitIn`.
4. Take the next card. A parked card does not count toward `--max`.

**Resuming.** When the person approves the gate in the chat, or the question is answered (in the
chat, or by a human on the card):
- `/task` writes it into `brief.md` (`gates:`, or the answer; a pick is written under its card's
  key, and also goes into the routed command's decision store, `decide-before-change.md` § 9) and
  pushes it. An answer given in the chat is also posted as an Answer comment (§ *Board comments*);
  a gate approval is not posted;
- it sets the status back to `approved`, and the card goes back to its origin list until its build goes on
  (straight to `start` when it goes on in the same turn).

The next run then dispatches the card again; `/add-feature` and `/fix-bug` get `--resume=<run-id>`, taken from the `run:` field of `brief.md`:
- **Same machine:** the run continues in the kept worktree, at the phase after the gate or the
  question. `/add-feature` resumes from its `run.json`; `/fix-bug` resumes from its markers
  (`diagnosis.md`, the red and green runs, `verdict.json`). Both honour `--resume=`. Any other
  command (`/optimize`, `/audit`, `/upgrade-dep`, a fixer) is dispatched again without `--resume`,
  in the kept worktree. `/task` first folds its writes to the brief and the store into the WIP commit, so a command that
  needs a clean tree starts clean. The command reads the brief's picks (the record folder) and its
  own store first,
  builds the picks, and asks nothing already decided. On another machine the brief comes from the
  shared `task-briefs` branch (study-before-build § 0), so the picks survive there too.
- **Another machine:** the worktree is not there, so the run cannot resume. It starts over with the
  approved brief. `/task` cuts the worktree in BRANCH: from the card's branch on the remote when it
  exists (a `fixLists` card's first build is kept), otherwise from `branchFrom`. The WIP code is
  not on that branch, so the new tests fail before any code. `wip/<branch>` stays, for reference
  only. Gate approvals are asked again, because the files they covered are written again. No PR is
  closed: the card's PRs never carried the WIP.

A finished run squashes its local WIP commit into the card's own commits before the push, and
deletes `wip/<branch>`. A worktree kept on one machine for a card that another machine finished
is removed by the next `/task` run on the first machine, with its local WIP commit. The card's
status is no longer `parked` there, so the worktree is no longer needed.

**Cards in parallel run only as sessions** (below), never as agents of this session:
a card's routed command runs with the Skill tool in a whole session, with the whole instruction set,
and the closure check is that session's; a card handed to an agent comes back as that agent's
summary of a build, which is the hand build this command refuses. (A subagent can start subagents —
Claude Code records them with `parentAgentId`, and the check reads their dispatch there — but a card
is still never built inside one.) **One card is one run and one `run.json`:** a card is never sliced across
agents; the routed command splits its own work where it can (lanes, a plan file run by
`/execute-plan`), inside that one run.

**Each card in its own full session** — the default for a call that builds more than one card;
`--sessions` · «كل كارت في سيشن» asks for it where the project set it off. The person types one
command, and every card, a small one too, is built by a session of its own with the whole
instruction set and the whole context, never by an agent that hands back a summary. The calling
session is the **dispatcher**: it understands, opens, checks and reports, and builds nothing.

1. **Understand everything first.** The dispatcher runs § *Refine mode* over the batch, so the person
   answers every question and approves every brief once, before any build. The answers must be in
   `brief.md` before a card's session opens: a running session does not take an answer relayed by
   another session as the person's, and is right not to.
2. **Order the cards.** From the briefs, list for each card the files, tables and flows it touches. Two
   cards that share one run one after the other, the second cut after the first is pushed; the rest run
   side by side, at most `sessions` of them (`.claude/task-flow.json`, default **2**: each runs tests on
   this machine). Free disk and memory are read before each opening, as
   [`agent-fanout.md`](../templates/snippets/agent-fanout.md) asks.
3. **Open a card's session**, with the permission mode, model and effort the person is working under (a
   session opened without them takes the saved settings):
   ```
   python3 .claude/scripts/card-sessions.py open <card-key> <ref> --title="<short title>" --mode=<permission mode> \
     --model=<model> [--effort=<level>] --words="--test=<level>" --beside="<the other cards in flight, and what they touch>"
   ```
   It prints the id and writes it in `brief.md` (`session:`). What a card's session is told is one text, in
   the script: "This session is the card's own: build this one card here and open no session", nobody is
   there to answer, a locked test is repaired there, one review round then one reader of the fixes, the branch joins no
   integration target there, its servers are stopped. A call with no test word opens each card at `--test=once`; a card that ships ahead of the batch is given its own. Never
   retype it, and add to `--words` only the words of the call that apply to a card (`--no-comment`,
   `--review-only`, `--to=`, `--ask`); `--here`, `--sessions`, `--drain`, `--max` and `--from` never go there.
   With no `worktree` in the `git` block, add `--no-worktree`. (The global `~/.claude/scripts/card-sessions.py`
   where the project has no copy.)
   **Small cards may share one session** (`path: small`, [`card-paths.md`](../templates/snippets/card-paths.md)) when the
   project's rules do not ask for one each: open it for the first; when that card is read, send the next to the same one,
   `card-sessions.py resume <id> "/task <ref> --test=<level> The brief is approved. The same terms as the card before."`,
   and write its id on that card's `session:` line. Each still has its own branch, record and PR.
4. **The task file** is what the session leaves (§ *The task file*): its state, every step ticked with
   its commit and proof or skipped with why, what happened, every decision the brief did not name.
5. **Wait without polling by hand**: one background command per card, `card-sessions.py wait <id>`. It ends
   when the session stops, or when its last turn is over though the list still says `working` (a server
   it left running holds it: a card once stood finished for hours that way), and prints which.
   - `blocked` → the session waits for the person (under `midRun: park` a card's session parks the
     piece instead and goes on, so `blocked` is only § 6 of `ask-policy.md`). Tell them at once, in one line: the card, the
     question, and where to answer it (`claude attach <id>`, the `claude agents` list, or that session on
     the phone when Remote Control is on). Never answer for them. The other cards go on.
   - `done` → step 6. `failed`, `stopped`, or a task file not `done` → say so, with the last lines of
     `claude logs <id>` and `task-file.py where`; a session opened again with the same line goes on
     from the file. The card is not built until it is proved.
6. **Check each card yourself before telling it as built**, in the worktree its session left (the run folder,
   the reviews and the red run are only there; a copy cut from the branch has none), removed once the card is
   read and its findings are fixed: the closure check and the run record on the
   record folder (`python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<the card's worktree>`), and the PR's own state. The card's own second reader has read it (`card-run-record.md` § 7): dispatch another
   only when the record holds none. What these find goes, all at once, to the card's own session, which still
   holds the work: `card-sessions.py resume <id> "<findings>"` (never a bare `claude --bg --resume`: on a
   session still going down it opens a copy), then the wait again.
7. **Join the batch once.** With an integration target in `git.prTo`, the cards' sessions open only the PR into
   `branchFrom`'s side; when the last card is read, the dispatcher joins every branch onto that target one
   after another, resolves each shared file once, opens those PRs and tests the joined branch once. Joining
   card by card met the same conflicts again for each card, and tested each join.
8. **One report at the end**, the chat form of § *Refine mode* step 6; the batch is first read in
   pairs (below). The person reads this report, not the ones the cards' sessions printed, so it carries
   each card's end (what was done, what differs from the plan) and every `open` note of every card, whole:
   `python3 .claude/scripts/task-file.py report <task file>` prints them. The dispatcher writes the answer on its row
   in the card's task file, commits that file alone on the card's branch and pushes it; once the card is
   merged, on a `docs/` branch cut from `branchFrom`. A finished session is stopped (`claude stop <id>`);
   its conversation stays, to open and read.

A card's session does its own board and remote writes: it is a whole `/task`. Without `claude --bg`,
say so and build the cards in this session, one after another; never fall back to agents, and never
in silence.

**A batch is read in pairs before it merges onto an integration target.** Before the person's
word merges two or more of the drain's cards into a target other than `branchFrom` (and before the
batch's single test under `--test=once`), list every pair of the batch's branches whose diffs
against `branchFrom` share a file — the project's own script when it ships one
(`scripts/card-pairs.sh`), else `comm -12` of the two `git diff --name-only` lists, leaving out the
lockfile and generated files. Each pair gets one read of the two changes together, as the
behaviour they make between them: a gate one card adds that the other card's door does not pass,
a conflict resolution that drops a name, two migrations safe in one order only. A defect one card
has alone is fixed on that card's branch; a defect only the two make together is fixed where
`/merge-to` § *Where a fix goes* says (the branch that lands second takes the other in); either
way the card's PR into every target carries the fix. No
pair, nothing to read; the summary says how many pairs were read.

## Refine mode (`refine`) — understand every card before any code

A card built on an assumption comes back from QA. A question asked after the build is a question
the owner had to answer twice. `refine` does the understanding for the whole batch first, and
builds nothing.

**The story of one card.** When the person asks for a card's story ("write it as a user story",
"study it and write it"), the card is studied and its description written by
[`user-story.md`](../templates/snippets/user-story.md), on any card, in any list. The story is the
request in the team's words, so it goes on the card; the brief, plan and approval still do not
(§ *Board comments*). It moves no card and is not an approval.

0. **Sync the shared briefs** (`task-briefs.py pull`, then `push --all`; § *Board comments*), so
   a card another machine already briefed is not studied again, and this machine's own briefs
   reach the others.
1. **Read every card in the pick lists, and in `waitIn`**, the same way Phase 1 reads one: description, every
   comment, attachments, labels. With `onlyMembers` (§ *Board flow*), a card that is not wholly
   the token's account's is skipped first and listed on the page as skipped, with its members. A card in `waitIn` is checked for the answers or approval it was
   waiting for. Once it has them, its brief is updated (§ 7). A card with nothing left to settle
   goes back to its origin list; any other card stays and waits.
2. **Study each card** with [`study-before-build.md`](../templates/snippets/study-before-build.md),
   § 1–6, § 2b included (what the thing is, the inherits table, the walk as its users, deciding
   like its product owner):
   - the business rules of its area;
   - what exists in the code, and a precedent to follow;
   - every place the change applies, and every action on the record (§ 2b);
   - what already exists, counted (§ 4);
   - conflicts with today's rules, tests and ADRs, and the gaps in the card itself (§ 5);
   - its questions, in two stages (§ 6): the writer's search, then one fresh second reader for the
     whole batch, who gets only the sources and the bare questions. Before the first question,
     `task-file.py index` rebuilds the lessons page, and every file its `asked-though-written`
     lines name is read (§ *The task file*).

   Cards in the same batch that touch the same flow are read together, and each brief names the
   other.

   **More than four cards are studied by agents side by side**
   ([`agent-fanout.md`](../templates/snippets/agent-fanout.md)), two to four cards each, cards on one
   flow in the same group. Each agent gets its cards' keys and origin lists, this step and
   `study-before-build.md`, the policy `task-file.py policy` printed, and a scratch folder of its own
   (two agents reading live data through one shared file read each other's answer). It writes only its
   cards' folders, and posts, moves and pushes nothing. The second readers (§ 6) are fresh agents; what
   they find goes back to the agent that studied the card.
3. **Write it once**, to `ops-local/refine/<card-key>/brief.md`, `study.md` and, when it has
   questions, `questions.md` (§ 0, § 6, § 10), and
   push the batch in one call once every card is written (`task-briefs.py push <card-key>…`, so the
   project's pre-push hook runs once). The brief's header records the card's origin
   list, and its tracker id and short link on a `card-id:` line (the PR and review-list gate,
   `card-record-gate.sh`, finds the card by them). The build and its design start from these files instead of searching again.
   Before the push, **a second reader reads every brief** (§ 6), what it finds is closed in the
   brief's own lines, and `task-file.py brief <folder>` and the list's study check run on each card: a
   card that fails either is not ready, on the page or on the branch.
4. **Post only the questions on the card**, and only those `questions-check.py <folder> --required`
   prints under "May be sent" (§ 6); a non-zero exit posts none. A brief with open questions gets one questions comment
   (§ *Board comments*) in the card's language. A brief with none posts nothing on the card. The
   brief itself is never posted: it is for the person, in the chat. A card whose `brief.md` is
   current is not re-briefed, and its questions are not posted again. Nor is a question already in
   an unanswered questions comment on the card (first line «أسئلة» / «Questions»), as on a machine
   without the shared briefs: that comment's id goes into `posted:` instead. It is re-briefed only when a
   human comment changed what is asked (§ 7).
5. **A card with open questions** moves to `waitIn`. A card without any stays where it is, with
   status `awaiting approval` (or `approved` under `askPolicy` `plan: no`). The origin list in its header is
   the pick list it was in. A card read from `waitIn` keeps the origin it had (§ 0).
6. **One page for the person**, in `ops-local/refine/<YYYY-MM-DD>.md`, in the language the person
   writes in:
   - every card's path (small, medium, large) and why, which the person may change with a word;
   - every card's brief in three lines, with its § 2b sentence ("X is a kind of Y, differing only
     in Z") and its whole inherits table (the chat's short form names only the `question` lines);
   - its `Existing` and `Gaps` lines (§ 4, § 5), each gap with our proposal, and its `To approve` line
     (new copy, migrations) whole;
   - each decision that is our own addition, said to be ours (§ 5);
   - the cards another card replaced, to close, and finished work that is not in the tester's branch;
   - what the second reader (§ 6) found missing, and what became of it;
   - all the questions grouped by card, each with the nearest sentence and why it is not enough;
   - "Answered from the files": one line for each question the second reader dropped, with the
     sentence that answered it, so the person can correct a wrong reading; and the count written,
     dropped and sent;
   - the cards that need only an OK;
   - the cards `parked at gate`, each with its gate's summary from `brief.md`: a gate is approved
     only in the chat, so this page is where it is asked again.

   **The chat gets the short form:** two lists of card numbers with their links and at most one
   line each — ready for the OK, and waiting (on whose answer) — then the page's path, then a
   separate numbered list of what the person must decide now (an OK, a gate, a migration or new
   copy to approve), each item standing alone. No summaries beyond that unless asked. The person
   can answer and approve in one reply.
7. **Record the answers and the approval** (§ 7), in `brief.md`, then push every card the reply
   touched in one call, with the `posted:` ids of the questions and Answer comments of this run:
   - An answer given in the chat is written into the card's `brief.md` (the answer, who, when),
     and posted on the card as an Answer comment: one short line per answered question
     (§ *Board comments*).
   - The approval is written into `brief.md` only, never posted:
     - `approved by <role> <date> (said OK)` when the person said OK. A reply that tells the run to
       build the ready cards («ابدأ في اللي جاهز»), or starting the build right after the page, is
       that OK for every brief the page listed as ready, as written there; it is recorded with the
       person's words, and it approves no card the page listed as waiting. That build is a session
       per card when more than one card is ready (§ *Drain mode*);
     - `approved by <role> <date> (answers added no work)` when the answers added no work (§ 7).
       It never claims an OK nobody gave.

     A comment on the card cannot approve: the plan is not there to approve. A card comment
     answers the posted questions only; the OK and every gate approval come from the person in
     the chat (§ 7).
   - A card whose brief is now `approved` with no open question moves back to the origin list in
     its header.
   - The business rules files are **not** written here. An answer that settles a rule is recorded
     in `brief.md`, and the build's commit writes it to the rules files (§ 8).

## The task file — the plan before the code, ticked while it builds

Each card keeps ONE file in the project from its plan to its end, tracked on its branch and merged
with its code: `taskFile` (§ *Board flow*); its shape and commands are
[`task-file.md`](../templates/snippets/task-file.md), checked by `task-file.py`. It is the approved
brief grown into a plan, in the repository's language: once it is written, `brief.md` keeps only
its header and a `plan:` line, and no `ai/features/` folder is written for the card.

- **The plan, before any code** (Phase 2 PLAN), on the card's branch, once the brief is approved
  with no open question: what is asked, with the link; what it is a kind of; every question with
  its answer, role and date; what changes and where, each place searched again on this commit; what
  does not; the risks; the steps in order, each with its check. A small card's plan is `Asked` and
  `Steps`. The stage only reads: `task-file.py plan-commit` commits the file and refuses any other
  change.
- **`/task plan <ref>`** stops there: the branch is pushed (no PR, no board move), and the person
  gets the plan in the chat in their language, with the file's path. `/task <ref>` goes straight on.
- **Ticked as it goes:** each step's code is committed, then `task-file.py tick` commits its tick
  (time, commit, proof) on the card's branch.
- **Opened again** in any session (a closed session, a power cut, a parked card, a card's own session):
  Phase 1 finds the file, `task-file.py where` checks it against the code and says in one line
  where it stopped, and the build goes on from the step in hand. A drain uses the same file.
- **What the person settles before production** is a note in `## Before production`, written the
  moment it is found and never left to the end: a saved figure that moves, something refused that was
  accepted, a door left half-made, each with an example in numbers, how many it reaches, counted, and
  our proposal. An `open` note does not hold the card; it holds the production release
  (`task-file.py check <file> --stage=release`).
- **At the end:** `What happened` (the date, what changed for the user, what differs from the plan
  and why, each rule and the file it went to) and `What we learned` (a question whose answer was
  already written, and where; a step redone; a fault found after done, added when the card returns).
- **The index:** `task-file.py index`, at the start of refine, a drain or a run that asks, writes `_index.md` and
  `_lessons.md` beside the task files from every branch: generated, never typed, never committed.

## Board comments — what goes on the card

The card is read by the team: the owner, the tester, whoever picks it up next. A plan, an approval
or a run log on it is noise to them, and a tester who reads a plan tests the plan instead of the
product. `/task` writes three kinds of comment on a card, in the card's language, and nothing else:

1. **Questions** — opens «أسئلة» / «Questions», then one numbered question each, answerable with a
   word or a choice and explaining itself as `study-before-build.md` § 6 says: what the system does
   today, written out («النهارده: …», never "as today"), an example with names and numbers
   («مثال: …»), the options with what each changes, the recommended one marked, and the nearest
   sentence found with why it is not enough («أقرب جملة: …»). Only what `questions-check.py` prints
   as "May be sent" is posted (§ 6). Posted when a brief has an
   open question (refine, a single card, a drain), when a question appears during the build, and
   for a decision card a routed command raised (§ *Parking*). Only the question, that
   sentence and the options go on the card; the rest of the evidence and the costs stay in the files.
2. **Answer** — opens «إجابة» / «Answer», one short line per question answered in the chat: its
   number and the answer (`1. بوسطة بس`), posted as the next comment on every provider. A
   question a human answered on the card needs none.
3. **How to test** — the tester comment at the finish (Phase 5): the test steps, nothing else,
   except one block at its top when the requirement list has a line `skipped`, or a `question`
   whose answer deferred it: «مش في الجولة دي» / "Not in this round", then one line per such
   requirement in the card's language (`requirements-check.py` prints them). A line still `open`
   or `not built`, or a question with no answer, never gets this far: it stops the card (Phase 6). The tester then tests what was built, and the product owner sees what was not; a
   partial build tested as whole comes back as "not solved".

Everything else goes to the person, in the chat and in `brief.md`, never on the card: the plan, the
approval, a gate approval, a park or a halt, a works-as-designed note quoting the rule, the AC ✓/✗
list, the checks, the gate verdict, commit SHAs, the branch and PR links. No comment carries a
signature line.

**Telling `/task`'s comments from a human's.** They post under the token owner's name, so the
author does not tell them apart. Right after posting, `/task` records the new comment's id in the
card's `brief.md` header (`posted:`, `study-before-build.md` § 0) and pushes it. The briefs are
pulled before any comment is read (Phase 1 step 5), so the ids are known on every machine. A
comment is `/task`'s when:
- its id is in `posted:`;
- its first line is exactly «طريقة التست» / «How to test» (a session that died before recording
  the id, or a by-hand post after a failed write-back). A tester never opens a report that way, and
  reading one as a human's would send `/task`'s own steps to `/fix-bug` as a repro;
- it was posted before this rule and ends with the line `— /task` or a `Ref:` line, or opens with
  a commit SHA.

Any other comment is a human's. A questions or Answer comment whose id was lost is read as a
human's, which is harmless: it repeats a question already in the brief, or an answer already
recorded. A brief goes stale only when a human comment changes what is asked (§ 7).

**The plan is shared through git, not the card.** `brief.md` and `study.md` travel on the
project's `task-briefs` branch, which shares no history with the code:

```
python3 .claude/scripts/task-briefs.py pull                 # before reading any brief or comment
python3 .claude/scripts/task-briefs.py push --all           # right after the pull
python3 .claude/scripts/task-briefs.py push <card-key>…     # after every write to a brief
python3 .claude/scripts/task-briefs.py path <card-key>      # where that card's brief lives
```

(The global `~/.claude/scripts/task-briefs.py` runs where the project has no copy.) **`brief.md`
always means the main checkout's copy**, the folder `path` prints: the script works there also
when called from a card's worktree, so a brief written inside a worktree would never be pushed.
Parking, the `posted:` id written at the finish, and every other write from inside a card's
worktree go to that folder. The script keeps `ops-local/` out of `git status` through the
repository's local exclude file. A second machine or a teammate then reads the same plan,
answers, approval, gates, `posted:` ids, branch and PRs.

**A private board's unbuilt plans never reach a public repository through the `task-briefs`
branch.** (A card's task file still ships with its code.) The
script settles it itself before any push, so every command that pushes a brief gets the same
guard: `"shareBriefs": true | false`
in `.claude/task-flow.json` decides when present; otherwise a GitHub remote is read with
`gh repo view`, and a public repository gets nothing. With `shareBriefs: false` or a public
repository the briefs stay on this machine: a second machine studies a card again and asks for
its OK again, never re-posting a question already on the card.

Exit codes:
- **4, sharing not decided** (a non-GitHub remote, or `gh` could not tell): ask the person once
  whether the card briefs may travel on the project's `task-briefs` branch, write the answer as
  `shareBriefs` in `.claude/task-flow.json`, and push again.
- **1, refused or a conflict:** "pull first" means the branch changed a file since this
  machine's last sync: pull, then push again. A conflict means both sides changed it, and every
  pull says so until it is merged. Merge the `.remote` copy into the file: keep both sides' answers, approvals,
  gates and posted ids, and ask the person about a plan line that differs. Then delete the copy and
  push again. A push still sends the other cards it named. A card whose brief is in conflict is
  not built.
- **3, offline or refused:** say so in the report and go on with this machine's copy; the next
  push sends it. When the message names the project's pre-push hook, it will refuse every push of
  the branch: tell the person once, and the briefs stay on this machine until they change the hook.
- **2, usage or git error:** stop and show the person the message. Nothing was written.
- **0 with "no remote":** the briefs stay on this machine.

**Questions and answers are posted under «من غير كومنت» too**: they are how a card gets answered.
`--no-writeback` refuses refine and drain: without the board, no card's questions reach its owner.

## Add mode (`add <source>`) — turn a plan or a report into cards

Every audit, `/roadmap` plan and `/walk-scenarios` sheet ends in a list of work, and nothing put
that list on the board. `add` does. It creates cards and does no code work, so the lifecycle below
(Phase 1–7) does not run.

1. **Source.** A file is read whole: a spec, `ai/roadmap/plan.md`, an audit report, or
   `ai/scenarios/<flow>.md`. Pasted text works too.
2. **Split** into one card per item that ships on its own:
   - one roadmap step or one user story;
   - one audit finding — sibling sites that share one fix are one card;
   - one BREAKS case of a scenario sheet. An `untested` case on money, stock, status or
     permissions is a test card.

   Leave out what the source marks done, refuted, `n-a` or a point to check.
3. **Each card** is written in the board's language (read three of its cards first):
   - **title** — what to do, imperative;
   - **description** — why, citing the source line and the evidence `file:line`, then what to
     change. A card that holds a **user story** is studied and written by
     [`user-story.md`](../templates/snippets/user-story.md) instead: the rules first, numbered, then
     the cases, then criteria that each name their rule;
   - a **`## Acceptance Criteria`** section, one testable line per criterion. It is the section
     `/task` reads back as AC ([`task-providers.md`](../templates/integrations/task-providers.md)
     § AC parsing);
   - a **work-type label** from `labelRoutes` (Bug, Feature, UI/UX) plus the area labels the board
     already has. Never invent a label;
   - a **priority label** from `priorityLabels`, only when the source carries a severity;
   - **dependencies** as `After: <card title>`;
   - a closing **source line**: `Source: <path>:<line>`.
4. **Duplicates.** Search the board's open cards in every list for the same item: the same
   evidence `file:line`, or a near-identical title. A match is skipped and listed as
   `already on the board: <card url>`.
5. **Confirm once.** Show the cards (title, labels, target list) and the skipped duplicates, then
   ask once. Cards filed from `/analyze-task` or `/expand-task` also show each card's own brief in
   three lines; that OK is recorded as each card's approval in its `brief.md`, pushed to the
   `task-briefs` branch (§ *Board comments*). No brief is posted on a card. `--yes` skips the question. Cards are visible to the whole team.
6. **Create** in `task-flow.json`'s `addTo` list. Without it, use the board's first list that is not
   in `pickFrom`. New cards never land in a pick list on their own: a pick list is approved work,
   and a drain would start them unreviewed. The provider's **create** verb is in
   `task-providers.md`.
7. **Record.** In a source file this run may edit (under `ai/`), append ` → <card url>` to each item
   that became a card, so running it again skips them. Then append one line to `ai/_history.md`:
   `<iso> /task add <source> → <n> cards (<list>), <k> skipped as duplicates`.

## Status mode (`status [--since=7d]`) — where the work stands

A project manager's read of the week, from the board, the PRs, CI and the deploys. It is
read-only: it moves no card, posts nothing and writes only its report.

1. **Board.** Read every list in `task-flow.json`'s flow (pick lists, `start`, `review`, `addTo`,
   and Done when it exists):
   - the cards that moved in the window;
   - the cards in `start` longer than the window, as **stuck**;
   - the cards in `review` that the tester sent back (a `fixLists` card returning).
2. **PRs.** `gh pr list --state all --search "updated:>=<since>"`:
   - opened, merged and closed;
   - open with a failing check, or not mergeable;
   - open longer than the window with no review.
3. **CI and deploys.** The last run on each `git.prTo` branch, red or green. The deploys in the
   window, from the deploy ledger (`ai/runtime/deploys.md`) or the release tags, plus every revert
   or hotfix commit on the release branch.
4. **Delivery numbers**, each computed from the records above, never estimated:
   - **lead time** — card start move to its PR merged into the release branch, the median of the
     window;
   - **deploys** — how many reached the release branch's environment;
   - **change failure** — deploys followed by a revert or a hotfix, of all deploys;
   - **time to restore** — a hotfix's merge minus the bad deploy's time, the median.

   A number with no record behind it prints `not recorded`, never a guess.
5. **Risks**, ranked:
   - a stuck card on a money, stock, status or permission path;
   - a red CI on a `prTo` branch;
   - a PR that conflicts with its target;
   - a card the tester returned twice.

Print it in the language the person writes in, short enough to read in a minute. Write it to
`ops-local/status/<YYYY-MM-DD>.md`. `ops-local/` is gitignored; add it to `.gitignore` the first
time. Scheduled: `/schedule` → "every Sunday 09:00, run `/task status`".

## Phase 1 — Understand (resolve the task)
1. **Resolve provider** from `<ref>`:
   - URL → match host (`trello.com`→trello, `*.atlassian.net`/`/browse/`→jira, `linear.app`→linear, `app.clickup.com/t/`→clickup, `github.com/.../issues/`→github).
   - Prefix → `jira:` / `linear:` / `trello:` / `clickup:` / `gh:`.
   - Bare key shape → `PROJ-123`→jira, `ABC-123`→linear, `#42`→github (current repo).
   - `next` or bare → the provider of `.claude/task-flow.json` if it names one (`"provider"`), else the **single task-provider MCP present in `.mcp.json`** — or the single provider with creds in `.env` (trello/jira/linear/clickup/github). If more than one is configured and the ref is ambiguous → ask which provider (one question).
2. **Load credentials from `.env`** (an MCP spawned at editor startup without them 401s). Before any provider call:
   ```bash
   [ -f .env ] && set -a && . ./.env && set +a    # exports TRELLO_*/JIRA_*/LINEAR_*/CLICKUP_* for direct API calls
   ```
3. **Establish a WORKING provider connection** (MCP-first, REST-fallback — never halt while valid `.env` creds exist):
   - Probe the provider MCP (ToolSearch for its tools, then a cheap auth check — e.g. Trello `get_health` / a whoami call). **Exception:** an adapter that names REST as its primary channel (ClickUp — its MCP is OAuth-only and capped per day) uses REST whenever its token is set, and the MCP only without one.
   - **MCP healthy** → use it for fetch + write-back.
   - **MCP missing, OR returns 401 / auth failure / 0% health** → do NOT halt. Fall back to the provider's **direct REST API via Bash** using the `.env` creds loaded in step 2 (Trello: `curl "https://api.trello.com/1/cards/<id>?key=$TRELLO_API_KEY&token=$TRELLO_TOKEN&..."`; Jira/Linear: their REST/GraphQL endpoints). Fetch AND write-back both work over REST. Say in the run summary that REST was used.
   - **Only halt** if there is no provider MCP AND `.env` has no creds for the resolved provider → "Provider `<x>` not configured: add its creds to `.env` and run `/setup-project` (or `detect-mcp.sh --apply`)."
4. **Fetch + normalize** to the canonical **TaskSpec** over whichever channel works (MCP or REST), using that provider's adapter (field map in the reference doc). Read title, description, checklist/sub-issues, attachments metadata, labels, **every comment**, current status, and the status-flow target names. Trello does not return comments with the card — fetch them separately (`/cards/<id>/actions?filter=commentCard`), oldest first.
5. **Read the comments as part of the requirements**, on every card in every list — people clarify, narrow and add scope in comments far more often than they edit the description. **Sync the shared briefs first** (`task-briefs.py pull`, then `push --all`; § *Board comments*): the `posted:` ids that tell `/task`'s comments from a human's are in them.
   - A human comment that clarifies, adds or changes what is wanted is requirement text — it joins the description and can add AC.
   - **Conflict → the newest human statement wins** over the description and older comments; the brief names the conflict and which one was followed. A conflict no statement settles is a question in the brief, before any code.
   - **`/task`'s own earlier comments** (their ids are in `brief.md`'s `posted:` line; older ones end with `— /task` or a `Ref:` line, or open with a commit SHA — § *Board comments*) are history, never new requirements. They post under the token owner's name, so the author alone does not tell them apart. Its questions and Answer comments are recorded in `brief.md` (§ 0), which is their record; an older card may also carry a Plan, ✓ or Gate comment from before § *Board comments*, which `brief.md` records too.
   - Questions in comments that nobody answered → they join the brief's questions; the card is not built until they are answered.
   - Links and Drive files in comments are attachments (Phase 3).
6. **Study, brief, approval — before the start-move, for every card, refined or not.** Run
   [`study-before-build.md`](../templates/snippets/study-before-build.md) § 0–7 on the card, § 2b
   included. It
   reads the attachments, the tests and ADRs the card would change, and the target-only rules
   (Phase 3) **here**, so every question lands in the brief's one list.
   - **Files first.** Write `ops-local/refine/<card-key>/brief.md` and `study.md` (§ 0) before
     anyone approves, after the `git check-ignore` line, and push them.
   - **Questions pass two readers first** (§ 6), in every mode: `questions.md`, the second reader's
     verdicts, then `questions-check.py <folder> --required` at exit 0. Only what it prints as "May
     be sent" is a question of the brief; a dropped one is a decision with its quote. A question that
     appears during the build goes the same way before it is asked.
   - **Reuse.** A card whose `brief.md` is current is not studied again. Current means no human
     comment changed what is asked (§ 7). When `brief.md` is missing after the pull, a card
     briefed before § *Board comments* (it carries a Plan comment ending with `— /task`) gets its
     brief rebuilt once from those old comments, with its answers and approval, and pushed (§ 0);
     its questions are not asked again. Any other card has no brief yet: study it. When only
     `study.md` is missing, the study is re-run alone. It asks
     nothing new unless it finds something the approved brief did not cover; that is a change, and
     the card is re-briefed.
   - **A card whose task file exists** (on its branch here or on the remote, or on `wip/<branch>`)
     is not studied or planned again: `task-file.py where` says in one line where it stopped,
     which is told to the person, and the build goes on from the next step (§ *The task file*).
   - **Approved with no open question** → go on to Phase 2. Otherwise:
     - **a single card in a session:** post its questions on the card (none → nothing posted),
       print the brief, and wait for its answers, and under `plan: approve` its OK. A card `parked at gate` prints its gate's summary from
       `brief.md` and waits for the person's approval in the chat. Answers and the OK are recorded as in § *Refine mode* step 7;
     - **in a drain:** post its questions on the card (never one already there, § *Refine mode*
       step 4) and move it to `waitIn`; a brief with no
       question waits for the person's OK under `plan: approve`. Take the next unseen card.

   **No assumption ever fills a gap**: a gap is a question in the brief, and the card waits.

   **A Bug card whose reported behaviour is a recorded business rule** (§ 1) is not sent to
   `/fix-bug`. The brief quotes the rule and asks one question: keep it (works as designed) or
   change it?
   - **Keep:** the person's answer is posted like any other, one line under the question
     (§ *Board comments*). No works-as-designed note goes on the card; the rule it quotes goes to
     the person in the chat. The card moves to `statusFlow.review` with no code: a human closes it.
   - **Change:** the card is routed to `/add-feature` as a change request, whatever its labels say,
     with the rule change in its brief.

## Phase 2 — Organize (decompose)
```
0. ENV       — load .env creds; pick MCP if healthy, else REST fallback (never halt with valid creds)
1. RESOLVE   — provider + fetch + normalize → TaskSpec
2. INGEST    — download attachments, read specs/screenshots
3. STUDY     — study-before-build § 0–6: rules, what exists, precedent, what it is (§ 2b: kind of what, the inherits table, every action, the walk), places, what exists counted, conflicts, the card's gaps → study.md + brief.md; questions in two stages → questions.md + questions-check.py; a second reader on the brief (§ 6)
4. APPROVE   — the brief approved with no open question, or the card waits (Phase 1 step 6)
4a. PATH     — small, medium or large, by `requirements-check.py --path` over the files and lines the study expects (card-paths.md § 1); written on brief.md's `path:` line
4b. INSTALL  — the build can run and leave its record: the delivery pack (`plan-critic`, the delivery `/add-feature`), the routed command citing card-run-record.md, code-reviewer and test-reviewer, every reviewer it may dispatch carrying the findings clause, the current requirements-check.py — else stop: stale install (Phase 4)
4c. MARK     — write-back: move the source to `start` ("In Progress") as the work on it begins, before the branch and the plan (not under --no-writeback or `/task plan`)
5. BRANCH    — with task-flow.json `git`: cut the card's branch (and worktree) from branchFrom — a parked card reuses its kept worktree (on another machine: the card's remote branch, or branchFrom), a fixLists card its branch, named in brief.md's `branch:` line (no brief on this machine: the head branch of the PR whose body carries the card link, `gh pr list --state all --search "<card-url> in:body"`); write `branch:` to brief.md and push it
6. PLAN      — the task file (§ The task file): AC + subtasks → ordered steps, each with its check; read-only, committed by `task-file.py plan-commit`. `/task plan` stops here
7. EXECUTE   — `test-level.py set <level>` in the worktree; the previous build's record moved to `runs/<n>/` and `dispatched: <time> <head sha>` appended to brief.md (Phase 4); then, on the small and medium paths, build it here by card-paths.md § 2–3, asking the path again before the review (§ 4); on the large one, or for a command that keeps behaviour, dispatch the synthesized description with the Skill tool to the routed command (a /do route is settled first with `/do --route-only`), with --test=<level>, card=<key>, brief=approved, record=<folder>, plan=<task file>, drain=1 in a drain, --resume=<run-id> for a parked /add-feature or /fix-bug card; each step committed and ticked as it is done
8. VERIFY    — check each AC / subtask against the change; `test-level.py run` at the level (under `once`, the card's own checks; the batch is tested after its merge); run .claude/scripts/gate-check.py --local when the project has one; the second reader (second-reader-build.md); a returned card's PR opened before its return and still open: its title and body rewritten to what is built now (`gh pr edit`), then `pr text: <date>` in brief.md; the run record and the closure check (requirements-check.py on the record folder with the diff base, record-only beside the project's own closure check), and the task file's — a failure stops the card here
9. CLOSE     — under `ready`: open PR → draft, push, `test-level.py mark`, then PRs opened / made ready — else push + one PR per `git.prTo` target; write each PR link to brief.md's `pr:` line with its target and day, `(main, opened <YYYY-MM-DD>)`, later `(main, merged)`, and push it: the close reads there which PR is older than a return; the how-to-test comment on the source unless «من غير كومنت»; the rest of the summary to the person; move to Review (Done only on gate-check PASS)
```

## Phase 3 — Retrieve (ingest context)
These reads run inside the study (Phase 1 step 6), before the brief, so their questions join its one list.
- **ALWAYS** — see [`templates/snippets/phase-3-always-reads.md`](../templates/snippets/phase-3-always-reads.md).
- **Attachments** → download to `.claude/tasks/<provider>-<key>/` and classify. Before the first download, check `git check-ignore -q .claude/tasks/`; if it is not ignored, append `.claude/tasks/` to `.gitignore` — card screenshots are working copies of the tracker's files, never source:
  - image (png/jpg/gif) → **design/repro reference** (feed to UI work; if it's an error screenshot, treat as the bug repro).
  - `.md`/`.txt`/`.pdf`/`.docx` → **spec** (read fully; its content is part of the requirements).
  - code/diff/`.json`/`.csv` → **reference data / fixtures**.
- **Google Drive links** (attachment URLs or links in the description: `drive.google.com/file/d/<id>`, `open?id=<id>`) → fetch `https://drive.google.com/uc?export=download&id=<id>` into the same folder. A response that is an HTML sign-in page, not the file, means the link is not shared as "Anyone with the link": record it as unreadable, carry on, and name it in the person's report so the card owner can be asked to re-share it. Never ask for Google credentials.
- **Description and comment links** to other cards/issues → fetch titles for context (do NOT recurse into doing them). Images and Drive links posted in comments are attachments, same rules as above.
- **Does the card overturn an earlier decision?** State the card's rule in one sentence ("a marketer's order counts once the carrier confirms it"). Search the tests and `ai/decisions/` for its key nouns, and read what they assume. A test or ADR that asserts the opposite is a conflict: it is a question in the brief, naming the test or ADR and the line — "the card says X; `<spec file>:<line>` pins Y; which holds?". None found → the brief's study says `Prior decisions: none contradicted`.
- **Has a PR target already changed these files?** With a `git` block whose `prTo` names a branch
  other than `branchFrom` (cut from `origin/main`, PR into `staging` too), list the files the plan
  will touch and run `git log <branchFrom>..origin/<target> -- <files>`. For each file the target
  changed, read the target's version (`git show origin/<target>:<file>`). Name in the brief every
  rule that exists only on the target and that the card must respect. The branch is still cut
  from `branchFrom`. None → say `Target-only changes: none` in the study.

## Phase 4 — Generate (execute the work)
- Synthesize a single, faithful description from `title` + `description` + the requirement-bearing `comments` + `acceptanceCriteria` + `subtasks` + attachment findings — verbatim intent, not paraphrased away; where a comment overrode the description, the comment's version is the one dispatched. Name the card's labels in it (`Labels: Bug, Database`) — the area labels are the only place that context survives.
- **`--prompt-only`** (emit, don't execute) → **STOP here.** Print a clean, paste-ready prompt block and do NOT dispatch, do NOT write back. Format:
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
  The "Suggested command" line uses `--to`'s value if given, else the command `/do` would route to. Then end the run.
  **Output integrity** — `/refine-prompt`'s bar: no corruption artifacts, every identifier spelled one way, every hedge collected, not buried inline. A *deep* class-tailored prompt is `/refine-prompt`'s job.
- **`--to=<command>`** (pin the target) → skip `/do` routing; dispatch the synthesized description **directly** to `/<command>` (must exist in this repo). Without `--to`, the target is picked in this order: a card whose brief changes a recorded rule (the person chose "change", Phase 1 step 6) → `/add-feature`; a `fixLists` card → `/fix-bug`; the first `labelRoutes` match → its command, dispatched exactly as `--to` would; otherwise the route `/do --route-only` names (below), dispatched to that command directly.
- **The path decides who builds** ([`card-paths.md`](../templates/snippets/card-paths.md)). When the target is
  `/add-feature` or `/fix-bug` and `--to` did not name it, brief.md's `path:` is read: **small** and **medium** are built by
  this session, by that page's recipe, with `"command": "task"` in `run.json`; **large** is dispatched as below. Any
  other target is dispatched whatever the size. The recipe is not a lighter promise: the failing test, the reader who did
  not build it, the record and the closure check are the same, and the check computes the path again from the real diff.
- **The route is settled before the install check.** A card with no `--to`, no rule change, no
  `fixLists` origin and no `labelRoutes` match is routed by `/do --route-only <the synthesized
  description>` first, and dispatched to the command that line names, never to `/do` itself.
  Under `card=` the target must be one of the commands that keep a run record — `/add-feature`,
  `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize` (`card-run-record.md` § 2); any other route
  (`/polish`, `/align`, `/unify-surfaces`, `/upgrade-dep`, …) stops the card with the route named,
  for the person to re-label it or run that command outside `/task`. A card whose ask spans two
  commands is refused the same way: one card is one run.
- **The dispatch of a large card is the Skill tool, and it is a hard step.** The routed command is
  invoked with the Skill tool — `Skill("<command>", "<the synthesized description> card=<key>
  brief=approved record=<folder> plan=<task file> --test=<level> …")` — never by reading its file
  and following it here. **Building a dispatched card in this session is refused:** no product source of it is
  edited by `/task` itself, nor by an agent it briefs by hand; `/task`'s own writes are then the task
  file, `brief.md`, the board and the commit of what the routed command left uncommitted. When the
  Skill tool cannot run the command (not installed, refused, a level-D command), the card stops with
  that reason (§ *If the run halts after the card was marked*); a hand build is never the fallback.
  The routed command writes the card's run record into `record=`
  ([`card-run-record.md`](../templates/snippets/card-run-record.md)): `run.json`, `design.md`,
  `review.md`. A card with no `run.json` does not close (Phase 6).
- **A stale install stops the card before the start-move** (Phase 2 step 4b). The record can
  only hold when every piece that writes or checks it is the current one, so `/task` checks, in
  the project (a plugin install of the same pack counts as installed):
  1. the delivery pack: the bare `.claude/commands/add-feature.md` carries `pack: delivery` and
     `plan-critic` is installed (`.claude/agents/plan-critic.md`) — under `/task` it reads every
     design above trivial before code;
  2. the command the card is routed to cites `card-run-record.md` — an older copy builds and
     writes no record;
  3. `code-reviewer` and `test-reviewer` are installed (`.claude/agents/`) —
     and every reviewer the card may dispatch (these two and the area reviewers of item 6) carries
     the findings clause: `grep -q 'refract/findings/v1' .claude/agents/<agent>.md`. A reviewer
     without it answers in markdown, `persist-review.sh` stamps nothing, and the card is refused
     after the whole build;
  4. the closure check it will run is the current one: `python3 .claude/scripts/requirements-check.py --version`
     (the global copy where the project has none) prints `requirements-check record 12` or later (the PR gate, `card-record-gate.sh`, needs record 8's `--session`; record 9 holds the list to the project's `actions` / `recordKinds`, its Gaps and What already exists; record 10 holds the `red` stage, the verifier's PASS and the a11y review by `ux-reviewer` where ui-ux is installed; record 11 one review round and the small card's one reviewer; record 12 the three paths) —
     an older copy drops every flag it does not know and passes — and `refract_records.py`, which
     the check reads the reviewers' stamps with, is beside it;
  5. a project whose `.claude/task-flow.json` says `"multiTenant": true` lists `areaPaths.tenant`
     (`card-run-record.md` § 5) — without it no path asks for the tenant reviewer;
  6. the reviewer of every area the brief's places reach (`card-run-record.md` § 5) is installed;
     one that is not is named to the person before the build, since the card will not close
     without it.

  Any of 1–5 missing → say `Stale install: <what> — run /setup-project --refresh.` (for 2:
  `Stale install: /<command> predates the run record — run /setup-project --refresh.`; for a
  reviewer in 3: `Stale install: <agent> lacks the findings clause — run /setup-project --refresh.`,
  one line per reviewer, naming its file), and stop,
  as `/do` does for a pre-delivery `/add-feature` (`do.md` § *Variants*). The card is not moved and
  nothing is built, so the check's "built outside the routed command" never fires on a card that
  was routed to a stale command.
- **Before every dispatch that starts a build** (a first build, a card back from a `fixLists`
  list), `/task` moves the record a previous build left in the record folder — `run.json`,
  `design.md`, `review.md`, `review-*.json`, `second-reader.md` — into `runs/<n>/`, and appends
  `dispatched: <time> <head sha>` to `brief.md` (ISO-8601 time, the worktree's `HEAD`); the dispatch
  carries both, and the routed command writes them into `run.json` as `dispatch`. A card back
  from QA therefore never closes on its first build's record. A resume is not a new build: nothing
  moves, and the re-dispatch carries `--resume=<run-id>` where the command takes one, else
  `resume=1`; the command then appends to the record (new stages, new findings, a new `review`
  stage after a fix) and never reopens or rewrites what is there.
- **One review rule under `/task`** ([`card-run-record.md`](../templates/snippets/card-run-record.md)
  § 5): whatever the routed command's tier table says, one round of the whole panel, `code-reviewer`,
  `test-reviewer` and the reviewer of every area the diff touches (api, ui, i18n, a11y, tenant, schema,
  security, money), with the second reader in it, then one reader of the fixes; a small card is read by
  `code-reviewer` beside its risky areas' reviewers; the fixes are read again until a reading has no important finding. Every tier, trivial included; trivial skips only
  the design read. Each is briefed with the
  card's `run_id` and ends with its `refract/findings/v1` object, which `persist-review.sh` stamps
  under `ai/runs/<run_id>/reviews/`, where the closure check reads it. The dispatched description
  carries the line "Under `/task`: the review rule of `card-run-record.md` § 5 and the design read
  of § 6 apply; write the run record into `record=` as you go, with the `dispatch` from brief.md."
  A command's own reviewer tables add to that floor.
- **`--to=` naming a level-D command** (its frontmatter carries `disable-model-invocation: true` — deploy, rollback, provisioning, the mutating migration commands, `/delegate`, `/setup-project*`) is NOT dispatched: the Skill tool refuses it, and a human types those (H3). Run Phase 1–3 as normal, then print the exact `/<command> <synthesized description>` for the user to type and end the run without write-back — the same hand-back `/do` performs.
- A card spanning an endpoint AND its UI goes to `/add-feature` with both lanes: one run, one record. One card is never split across two routed commands, since each would leave a record of half the card.
- **The plan travels with the dispatch.** `record=` names the brief's folder, `ops-local/refine/<card-key>/` (the main checkout's copy, § *Board comments*); nothing in it is committed, since the task file is the card's committed record. Dispatch with `card=<key>`, `brief=approved`, `record=<that folder>`, `plan=<task file>`, `drain=1` inside a drain, and `--resume=<run-id>` for a parked `/add-feature` or `/fix-bug` card; through `/do` the fields are forwarded unchanged. The dispatched description opens with the task file's plan and the line "This plan is approved; do not study or ask again. Build its steps in order: build a step, run its check, commit its code, then `task-file.py tick <file> <n> --proof …`. What a customer would meet and the person has to settle before a release (a saved figure that moves, something refused that was accepted, a door left half-made) goes into the file's `## Before production` the moment you find it, as a note or, at the end, `None: <why>` (`task-file.md`)." A decision card the routed command raises itself is picked as the project's `askPolicy` says (`decide-before-change.md` § 8): under `technical: decide` a technical card takes its `Recommend:` line, which is written to the command's store as decided by the run, built, and listed in the end report; it is held out and returned as `NEEDS_INPUT` (§ Parking) only under `technical: ask`, or when the card is a business one or an `ask-policy.md` § 6 one. `design.md` and `acceptance.md`, where the routed command writes them, stay in that folder as working notes.
  - **`/task` closes the file, and commits it by name.** A card on the small or medium path is committed step by step by this session, before its review. The routed command commits its own code, before its review. When it returns with code still uncommitted, `/task` resumes it (`resume=1`) to commit and review that code; it never commits product code itself, since a commit after the last `review` stage fails the closure check. It then writes the task file's `What happened` (from the diff, the plan and `design.md`) and `What we learned`, runs `python3 .claude/scripts/task-file.py check <file> --stage=close --record=<record folder>`, commits the file, and pushes.
- **With a `git` block** (§ *Board flow*), the card's branch — and its worktree — is cut before the dispatch, and the routed command runs inside it. A card that re-enters from `fixLists` and already has its branch (brief.md's `branch:` line, on any machine) reuses that branch, recreating the worktree from it, instead of cutting a second one.

### If the run halts after the card was marked

Phase 5's "On start" move happens BEFORE the work, so from then on the card reads **In Progress
on a board other people watch**, and every halt (a routing refusal, a `/do` failure, an
interrupted session) leaves that state behind where a teammate sees it.

**On any halt after the start-move, and before the finish-move:**

1. **Do not leave the board lying.** The card's position is what the board shows (step 2): a card
   silently stuck In Progress is worse than a failed one — it reads as work in flight and blocks
   whoever would pick it up. What was attempted, what stopped it, and any commit SHA(s) already
   made go to the person in the report and into `brief.md`, never in a card comment
   (§ *Board comments*).
2. **Move it back to `statusFlow.start`'s predecessor** (the list/state it came from, captured in
   Phase 1) **unless code was already committed** — in which case leave it In Progress, because
   the branch really does carry partial work and moving it back would misreport that too.
3. **Tell the user both facts explicitly**: where the card now sits, and what exists locally
   (branch, commits, files). Never end a halted run without saying what state the tracker is in.
4. **If the move itself fails**, fall through to the same four steps Phase 5 uses for a failed
   write-back: print the exact command to run it by hand, and record `writeback=FAILED(<reason>)`
   in the local audit line.

Under `--no-writeback` there is nothing to undo — no start-move happened. Under `--prompt-only`
the run ends before Phase 4 dispatches, so it never reaches the start-move either.

## Phase 5 — Update (write back to the source)
Skipped entirely under `--prompt-only` (nothing was executed). Otherwise, unless `--no-writeback`:
- **On start** — move the source to its `statusFlow.start` (Trello list / Jira transition / Linear state / GitHub `in-progress` label).
  It moves the moment the work begins, from whichever list it is in: a new card, a parked or returned one that goes on, a session woken with findings. The board shows what is being worked on now.
- **Under «من غير كومنت»** the tester comment below is not posted; the moves still happen, and the report to the person carries what it would have said. The questions and answer comments are still posted (§ *Board comments*).
- **On finish — only after Phase 6 has run.** The finish write-back reports what Phase 6 validated; it never precedes it, and a card is never moved on the strength of "the routed command said done". Post the **tester comment** via the adapter's comment verb, in the card's language, and record its id in `brief.md`'s `posted:` line. Questions are not asked here: they were asked in the brief, before the build.

  **The tester comment** is the test steps and nothing else. It opens «طريقة التست» / «How to test», then numbered steps in the product's own UI: where to go, what to do, what should happen. Include the edge case the fix is about (the input that used to break) and any data the tester needs. Its reader is the tester, and it is read in a minute. The steps come from the requirement list (Phase 6), and a line `skipped` or deferred by its answer opens the comment in its «مش في الجولة دي» / "Not in this round" block (§ *Board comments*).

  Not in it: what changed, the AC ✓/✗ list, checks, the gate verdict, the commit SHA, the branch or the PR link. Those go to the person in the run's report, and the SHA, branch and PR into `ai/_history.md` and the PR itself (§ *Board comments*). Tick completed checklist items / close sub-issues.

  **A question that appears only during the build** — something the code showed that no reading could — stops the card before the finish move. Post it in a **questions comment** in the shape § *Board comments* gives (today, an example, the options). Then move the card to `waitIn` (or leave it In Progress, with the branch pushed), **never to review**. A card does not reach the review list carrying an open question, and nothing is built on «افترضت».
- **Move** to `statusFlow.review` by default (a human verifies). Move to `statusFlow.done` only when ALL hold: `task-flow.json` does not set `done: null`; `--review-only` is NOT set; Phase 6 validated every AC ✓; and `python3 .claude/scripts/gate-check.py --local` ended `verdict: PASS` for the committed change (evidence in `.claude/evidence/<sha>/`). A `FAIL` verdict — or a failing G0, the acceptance lock, in any mode — moves the card nowhere: it stays where the start-move put it, the blocking gates go to the person, and the routed command is resumed to fix the cause; `card-record-gate.sh` refuses the review move and the PR while the card worktree's evidence for its `HEAD` records it. An `UNVERIFIED` verdict moves to Review with that line in the person's report, never on the card; a project with no `gate-check.py` moves to Review — never to Done either way. A failing closure or requirement check (Phase 6) moves the card nowhere: it stays where the start-move put it, and the open lines go to the person. **Never delete** a card/issue.
- **Write-back is post-execution — the work is already done and committed.** A failed status move / comment post (MCP error, REST 4xx/5xx, network) must NOT lose the work or leave the user without a record. When write-back fails AFTER execution:
  1. Do NOT halt silently and do NOT retry-loop forever (one retry max).
  2. **Print the exact comment body** that failed to post (the test steps) so nothing is lost. It opens «طريقة التست» / «How to test», so a by-hand post is still read as `/task`'s (§ *Board comments*).
  3. **Print the exact command the user can run to post it manually** — the same channel that was being used: the MCP tool call args, OR a ready-to-paste `curl`/REST command using `.env` creds (e.g. Trello `curl -X POST "https://api.trello.com/1/cards/<id>/actions/comments?key=$TRELLO_API_KEY&token=$TRELLO_TOKEN&text=<body>"`; Jira/Linear comment endpoints similarly). Include the status-move command too.
  4. **STILL append the local audit line** (below) with a `writeback=FAILED(<reason>)` marker so the history reflects reality — the execution happened even though the source wasn't updated.
- Append a local audit line to `ai/_history.md` (**create the file with a `# Task history` header if absent** — never assume it exists): `<iso> /task <provider>:<key> → /<routed-command> → <review|done>` (on write-back failure, append ` writeback=FAILED(<reason>)`; with no `gate-check.py` in the project, append ` gate=none`; with a `git` block, append ` branch=<branch>`, plus ` pr=FAILED(<reason>)` when a push or PR was refused; with a `testing.json`, append ` tests=<level>:<PASS|FAIL|none>`).

## Phase 6 — Validate (verify against the card)
Runs BEFORE Phase 5's finish write-back: the on-start move happens before the work, the on-finish move waits for this phase.
- Each `acceptanceCriteria` item → checked against the actual change (test, run, or inspection). Empty AC → verify the title's intent is satisfied.
- **The second reader, with a fixed prompt.** Once the routed command returns, dispatch one agent
  that did not build the card with the prompt in
  [`second-reader-build.md`](../templates/snippets/second-reader-build.md), verbatim, filling only
  the card key, the record folder, the worktree, the card's base and its `run_id` — never a narrower prompt, never
  the task file or the builder's account. It covers the behaviour (each requirement line against the
  code) AND the build (every reader of a fact, one source per fact, the server holding what the
  screen refuses, reuse over rewrite, an edit log for money fields, comments the diff made false).
  It writes `second-reader.md` into the record folder; each finding is copied into `review.md`
  under `## second-reader`, and the `second-reader` stage and agent are added to `run.json` —
  the only lines of the record `/task` writes (`card-run-record.md` § 1). **A finding is fixed by
  the routed command, never by `/task`:** resume it with the Skill tool (`--resume=<run-id>` where
  it takes one, else a re-dispatch in the kept worktree carrying the finding); it fixes, commits
  and reports the sha, and `/task` writes `fixed <sha>` on the line. One not fixed is
  `decided — <reason>` or `asked — <where>`.
- **The run record holds** ([`card-run-record.md`](../templates/snippets/card-run-record.md) § 8),
  read against git and the reviewers' stamps, never against the builder's account. Run `git fetch`
  first (a card built over hours, while the remote moved, is refused until the clone holds the
  remote's tip); `<base>` is then the card's merge-base, `git merge-base HEAD <branchFrom>`
  (`branchFrom` absent: the remote's default branch). Run it from the main checkout (or the global
  copy), never from the card's worktree, whose copy the builder can edit; it needs the machine's
  Claude Code transcripts, so it runs where the reviewers ran, and it asks the remote for
  `branchFrom`'s tip (an unreachable remote refuses the card):
  `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>`
  exits 0 — whole when the project has no closure check of its own, else
  `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree> --record-only`
  beside it (below). No `run.json` (built outside the routed command), a record of an earlier
  dispatch, a stage missing or out of order, the design read after the build began, a required
  reviewer absent or `UNREVIEWED`, an area the diff reaches with no reviewer, or a finding with no
  outcome stops the card here, like an open requirement line.
- **The requirement list closes the card** (`study-before-build.md` § 6, *The requirement list*). Every numbered line is ticked `built` (`file:line` + the test that holds it), `question` (posted, with its answer) or `skipped` (approved by a role or a name, with the date). One card is one run of its routed command, never sliced across agents; a command that splits its own work (lanes, a plan file run by `/execute-plan`) still closes here, against the same list, and a lane's notes are never the record of what was built. The builder ticks each line; the second reader checks it against the running build.
- **A skip is said, not noted.** Any "not done", "left out" or "nothing to build here, X already covers it" that an agent or a lane writes is copied to the list the moment it is read and reported to the person in their language in that turn. A reading that drops a step the spec names is a question for the spec's owner, never a decision.
- **The gate hook runs the same checks.** `card-record-gate.sh` runs, before `gh pr create` and before the move to the review list, the run record (`--record-only`), the list half — the project's `closureCheck` with the card's key when it names one, else `requirements-check.py` on the record folder's list (`--required` when the brief says `requirements: list`) — and `task-file.py check <task file> --stage=close --record=<record folder>`, each from the main checkout, all inside one budget (`REFRACT_CARD_GATE_TIMEOUT`, default 240 s for the whole hook, at most 280 s, under the 300 s `timeout` of its wiring); any non-zero exit, or a check the budget ends before it finishes, refuses the PR or the move with its output. Phase 6 still runs them first: the hook is what stops a session that skipped it.
- **The project's closure check decides, when it has one.** A project that ships `.claude/scripts/card-closure-check.*` (or names a `closureCheck` command in `.claude/task-flow.json`) gets it run with the card's key after the ticking, once the code is committed, and `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree> --record-only` beside it, since a project's own check reads the list and not the run record. A non-zero exit from either stops the card before the tester comment and the finish move, and its output goes to the person; the card does not reach the review list until it passes. Without one, `python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>` (`~/.claude/scripts/` where the project has no copy; `--required` when the brief's header says `requirements: list`) is the check: a line still empty, `not built`, `built` with no `file:line` + test, a question with no answer, `skipped` with no approver, an `Actions` cell left open, an action or kind of record the project names (`actions` / `recordKinds`) that the table neither holds nor leaves out with its reason, a gap with no proposal or state, or a group of existing records with no count exits 1, with the same effect. It is the default closure: a project's own check (`closureCheck`, or a shipped `card-closure-check.*`) takes over the list half only, and owes the same coverage — a project that wants nothing more than this list drops its own check rather than keep a second one. Then `task-file.py record` copies the list's Actions, Gaps and What already exists into the task file before it is closed (`task-file.md` § The stages). A small card (`requirements: steps`) has no file: its brief's `Steps` are ticked the same way, in the person's report. Its "Not in this round" lines are the tester comment's block. The routed command's own "COMPLETE" is a claim; the check's exit is the evidence.
- **Every rule the diff overturns is on the list.** List the test files whose expected values the diff changed (`git diff <branchFrom>... -- '*.spec.*' '*.test.*'`, the `expect(` lines). Each is a rule the card overturns: it maps to a requirement line, or to a decision in the brief ("today X; after this, Y"). One that maps to neither is a question for the person before the finish move. A behaviour the card drops is never listed under "unchanged". An expectation about something the card does not name (another store, another role) is compared with `<branchFrom>` before it is written: what the base does there stays, unless a line says otherwise.
- The tester's steps (§ *Board comments*) are written from the requirement list, never from the diff — steps copied from the build cannot show what the build left out.
- Tests run green (or explicitly report which fail) — with a `testing.json`, exactly the stages the test level names, via `test-level.py run`, and no more. Attachment-derived specs honored (e.g. screenshot layout matched).
- When the project has `.claude/scripts/gate-check.py`, run `python3 .claude/scripts/gate-check.py --local` once the change is committed and keep its last line (`verdict: PASS | FAIL | UNVERIFIED`) — it is the only verdict that can move the card to Done, and a `FAIL` (or G0 failing in any mode) stops the card before the tester comment and the finish move, like a failing closure check. No gate script → nothing to run and nothing to report on the card; the card stops at Review. The routed command's own "COMPLETE" is a claim; the gate's verdict is evidence.
- **The card's end is told to the person, in their language**, from the task file's `What happened`: what was done, what we met on the way, what differs from the plan and why (or that nothing does), and what is needed from them. **Every `open` note under `## Before production` is asked there, whole** (what happens, the example, how many it reaches, our proposal; `task-file.py report` prints them), and the answer is written on its row at once: `go: <their words> (the <role> <date>)`, `hold: <what is fixed first> (the <role> <date>)`, or `fixed: <where>` once it is. The close refuses a file planned from 2026-12-23 on with no such section, or a note with no number, no count or no proposal. The file on the branch is not the telling: a card closed with no such message is not finished.
- The ✓/✗ list in the person's report must reflect reality — never report an unmet AC as met.
- **The run's own decisions, under `askPolicy` `report: end`** ([`ask-policy.md`](../templates/snippets/ask-policy.md) § 5): the task file's `## Decisions` lists every choice the run made without asking, then `python3 .claude/scripts/task-file.py report <task file> --record=<record folder>` writes the one end report to the record folder and prints it; the person gets it with the ✓/✗ list, each line to approve or send back by number, then the parked questions and the notes that wait before production. `task-file.py check <task file> --stage=close --record=<record folder>` refuses the close while a question the run answered itself, or a finding closed `decided`, is off the list.
- When the brief says a business rule changes, the commit updates `ai/business-rules.md` in place and appends to `ai/business-rules-history.md` (`study-before-build.md` § 8); otherwise the card is not done.

## Phase 7 — Improve (feed the loop)
- If the same provider+pattern recurs, suggest `/task next --drain` or a scheduled drain.
- Every lesson goes into the task file's `What we learned` (§ *The task file*); `task-file.py index` gathers them by kind, so a repeated one is seen. An under-specified card is fixed in the ticket-writing: `/analyze-task` writes the next one studied.
- New provider needed? Point to the extension steps in the task-providers reference.

## Hard rules
- **One task at a time.** `<ref>` resolves to exactly one card/issue; a call that builds more than one card opens a session for each, or builds them here one after another, each closed before the next is fetched; cards run side by side only as sessions, never as agents of one session (§ *Drain mode*) — never several cards in one change, and never one card across several agents.
- **The routed command builds, never this session.** Phase 4 dispatches it with the Skill tool; a card with no run record does not close, and a stale install (no delivery pack) stops the card before the start-move.
- **`next` takes only from the pick lists**, or from the lists the person named with `--from` for that call, and with `onlyMembers` only the cards whose members are exactly that account (the rest listed as skipped). With a `task-flow.json`, a card outside `pickFrom` is never picked unless its list was named, and `done: null` is never overridden by a passing gate. `priorityLabels` reorder the pick lists; they never add a list to them.
- **Never merges.** With a `git` block, `/task` cuts the branch, pushes it and opens its PRs; merging any of them is a human's release call.
- **The full run only when named.** No level, no red stage and no missing command ever turns into `full`; and local test results never go on the card or the PR.
- **Read adapters, don't hard-code.** Provider field maps + status verbs come from `templates/integrations/task-providers.md`; tool names are discovered at runtime.
- **Never delete; never silently downgrade.** Write-back moves forward (start→review→done) or comments; destructive ops are out of scope.
- **Validate before write-back; Done needs a passing gate.** The finish move follows Phase 6, defaults to Review, and reaches Done only on gate-check `verdict: PASS` with every AC ✓. A card in Done that no gate passed tells the board the work was verified when it was not. A question found during the build stops the card before the tester comment and the finish move; it is never posted after them.
- **The card carries three kinds of comment only:** questions, answers, and the test steps (§ *Board comments*). The plan, approvals, gates, halts, checks, verdicts, SHAs and PR links go to the person and `brief.md`; no comment carries a signature line.
- **Understand first, plan second, build third.** No card is built on an assumption, none before its brief is approved and its plan committed, and none reaches the review list with an open question (§ *Refine mode*, § *The task file*).
- **Faithful execution.** The routed description preserves the card's intent verbatim — no scope drift, no silent omission of AC, and no human comment left unread.
- **Secrets stay in `.env`.** `/task` reads creds only via the provider MCP's env; it never prints or echoes tokens.

## Failure modes

Each has its section: a halt after the start-move (§ *If the run halts after the card was marked*),
a missing or 401 MCP (Phase 1 step 3), a failed write-back (Phase 5), a `task-briefs.py` conflict
(§ *Board comments*), no `gate-check.py` (Phase 6), a session that ended mid-build (§ *The task
file*). Besides them:
- **Card not found / no access** → halt; surface the provider's error verbatim.
- **Empty description AND empty AC AND vague title** → the brief says what is missing, its questions ask it, and the card waits in `waitIn`.
- **Routed specialist halts** (its own intent gate) → re-surface both routings; do not force, and do not build the card here instead.

## Examples
```
/task https://trello.com/c/aB12cD34
→ trello:aB12cD34 "Add refund button to order details" · 3 AC · 2 subtasks · 1 attachment (mock.png)
  → study → brief printed; 1 question posted on the card ("also on the merchant's order page?") → waits
  → the person answers «آه» and approves → moved to In Progress → /add-feature (brief=approved) …
  → plan in ai/tasks/aB12cD34.md, committed → 3 steps built and ticked → 3/3 AC ✓, tests green
  → What happened written, the file closed → test steps posted on the card → moved to Review

/task plan https://trello.com/c/aB12cD34
→ brief approved → branch cut → the plan (asked, kind of, answers, 6 places searched, 3 steps with
  their checks) committed and pushed → printed in the person's language → stops

/task https://trello.com/c/aB12cD34          (the session before it ended at step 2)
→ aB12cD34: 2 of 3 steps done (step 2: 8c1e2f0, 2026-12-19 14:02); next: step 3 — the merchant's page

/task PROJ-128
→ jira:PROJ-128 "Orders list crashes on empty filter" · repro screenshot attached
  → study: a real bug, no recorded rule allows it · brief with no questions → the person approves
  → In Progress → /fix-bug (brief=approved) … → repro fixed, regression test added → In Review

/task next --drain
→ 3 cards: a session each, 2 at a time · task-flow.json: pickFrom [Fixing, Approved] · review=Testing · done=null · waitIn=On Hold
  → Fixing: "Login rejects valid OTP" (approved brief; the tester's comment reports it unmet) → /fix-bug … → Testing
  → Approved: "Export attendance as CSV" [Feature, API] (approved brief) → labelRoutes → /add-feature … → Testing
  → Approved: "Bulk discount" (no brief yet) → brief pushed, 2 questions posted on the card → On Hold
  → no unseen card left → 2 built, 1 waiting for answers

/task next --drain جاهز
→ Test level: ready (from «جاهز»)
  → each card: stage 1 + stage 2 green in its worktree → pushed → commit marked `tested-locally` → PRs opened
  → report: trello:#231 — tests: stage 1 + stage 2 — PASS · trello:#232 — tests: stage 1 + stage 2 — FAIL at stage 2 (halted, card moved back)

/task https://trello.com/c/aB12cD34 من غير تيست من غير كومنت
→ Test level: no-test · tester comment off → brief approved first → tests written, none run here → no tester comment → Review

/task next
→ linear:ENG-44 "Tighten dashboard spacing" (top of my queue) → brief (no questions) → approved → /enhance-ui (brief=approved) … → steps ticked → In Review

/task https://trello.com/c/NBswBsfN --prompt-only
→ fetch + normalize, then PRINT a paste-ready prompt block (+ suggested command); no execution, no write-back

/task refine
→ 9 cards in Approved studied · 6 briefs ready · 3 with questions (moved to On Hold)
  → one page: each card's brief in three lines + 5 questions → the person answers and says «تمام»
  → answers written to each brief.md (pushed to task-briefs) and posted on the cards in one line each; the 3 cards go back to Approved
  → /task next --drain --max=9 builds the 9 (the 2 rule changes are written to the rules files in their own commits)

/task add ai/scenarios/return-request.md
→ 2 BREAKS + 1 untested refund case → 3 cards [Bug ×2, Test ×1] for Backlog · 0 already on the board
  → confirmed → created → each sheet row gets " → <card url>" · ai/_history.md: 3 cards (Backlog)

/task status
→ last 7 days · 9 cards moved (4 to Testing, 2 returned) · 2 stuck in In Progress > 7d
  → PRs: 6 merged, 3 open (1 failing check) · CI: staging green, main green · 2 deploys, 0 reverted
  → lead time 3.5 days (median) · risks: the stuck refund card (money path), PR #61 conflicts with staging
```

## Flags
| Flag | Effect |
|---|---|
| `--drain` | With `next`: work the pick lists, each card once and in a session of its own (§ *Drain mode*); build only approved briefs, brief the rest; stop when no unseen card is left, a card halts, or `--max` cards were built. |
| `--here` · «هنا» | With `--drain`, several refs or a refined batch: build the cards in this session, one after another, for this call only. |
| `--sessions` · «كل كارت في سيشن» | One full background session per card, understood first, checked and reported once by this one: what a call that builds more than one card does by itself; the flag asks for it where `sessionPerCard` is `false` (§ *Drain mode*). |
| `plan <ref>` | Write the card's plan into its task file on its branch and stop for the person to read it (§ *The task file*); `/task <ref>` plans and builds. |
| `refine` | Study every card in the pick lists, post only the questions on the cards, move cards with questions to `waitIn`, print one page of every brief and question; builds nothing (§ *Refine mode*). |
| `add <source>` | Turn a plan, spec, audit report or scenario sheet into new cards in `addTo` (§ *Add mode*); no code work. `--yes` skips the one confirmation. |
| `status [--since=7d]` | Where the work stands: board moves, stuck cards, PRs, CI, deploys, lead time and change failure from records, ranked risks (§ *Status mode*). Read-only. |
| `--max=N` | Cap a drain at N cards built (default 5); briefed or skipped cards do not count. |
| `--from=<list>[,<list>]` · «من <list> بس» | Take only from the named lists for this call (`next`, `--drain`, `refine`), in the order named; a list outside `pickFrom` is taken on the person's word and said so. See § *Board flow*. |
| `--prompt-only` | Fetch + normalize, then **print a paste-ready prompt and stop** — no `/do`, no execution, no write-back. Hand-off mode. |
| `--to=<command>` | Dispatch directly to `/<command>` instead of routing through `/do` (command must exist in this repo). |
| `--no-writeback` | Execute, but don't touch the source (no status move, no comment). A single card's brief is printed and approved in the session only, recorded in `brief.md`. Refused with `refine` and `--drain`. |
| `--review-only` | On finish, stop at the Review state — never auto-advance to Done. |
| `--test=<level>` · «جاهز» · «من غير تيست» · «تيست كامل» | Test level for every card in the call: testing.json's `default` else `stage2`, `ready`, `no-test`, `full`. See `templates/snippets/test-level.md`. |
| `--test=once` · «مرة واحدة» · «التيست في الاخر» | A batch: each card runs its own checks only; the batch is tested once after it merges onto the integration branch (§ *Words after the ref*). The default for more than one card. |
| `--no-comment` · «من غير كومنت» | Post no tester comment and no PR comment; moves still happen. Questions and answer comments are still posted. |
| `--ask` · "ask me" | For this call only, ask more than the project's `askPolicy`: technical points, the brief's OK and a mid-run question are asked in the session (`task-file.py policy --ask`). Nothing asks less; the setting itself is changed in `.claude/task-flow.json` ([`ask-policy.md`](../templates/snippets/ask-policy.md) § 1). |

## Related
- **Routes to**: `/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize` — the commands that keep a run record; `/do --route-only` names the one when no label or rule does.
- **Backed by**: provider MCPs wired in `scripts/detect-mcp.sh` (trello / jira / linear / github), gated on each repo's own `.env` creds.
- **Reference**: [`templates/integrations/task-providers.md`](../templates/integrations/task-providers.md) — canonical TaskSpec + adapters + extension steps.
- **Next**: `/merge-to <target>` — typed by whoever releases; merges the PRs this command opened after checking them together.
- **Run record**: [`card-run-record.md`](../templates/snippets/card-run-record.md) — what every routed command leaves in the record folder, the one review rule, the design read; [`second-reader-build.md`](../templates/snippets/second-reader-build.md) — the second reader's fixed prompt.
- **Sibling**: `/do` is intent→command routing; `/task` is source→spec→execute→write-back. `/task` asks `/do --route-only` for the route and dispatches the command itself.
