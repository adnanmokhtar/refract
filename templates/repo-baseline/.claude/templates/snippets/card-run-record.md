---
purpose: The record every command /task routes a card to keeps in the card's record folder (run.json, design.md, review.md), the one review rule and the one design read under /task, what /task itself adds, and what the closure check refuses — read against git and against the reviewers' own output as Claude Code and the SubagentStop hook wrote it, never against the builder's account.
---

# The card's run record — what ran, proved by files

MEASURED on a project that ran `/task` daily for a month, from its session transcripts: 0 of 22 card runs reached the
command `/task` routes to (`/add-feature`, `/fix-bug`, `/do`), 0 of 238 card-building agents did,
no architect or plan critic ever read a design, a second reader ran on 2 cards in 21, and every
card still closed. The session built the card itself, and the closing checks read only the
requirement list, which a hand build ticks as easily as a routed one. Then, once a record was
required, adversarial reviewers wrote records by hand that passed: first a verdict file, then a
stamp made by piping invented input into the stamping engine. So the record rests on what the
builder does not write: git, and each reviewer's output as Claude Code recorded the reviewer
returning it.

## 1. Who writes what, and where

Under `/task` (a dispatch carrying `card=` and `record=`), the command `/task` routed the card to —
`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor` or `/optimize`, or `/task`'s own session on the small and medium
paths ([`card-paths.md`](card-paths.md)), which then does all that "the routed command" does below — opens a run folder
`ai/runs/<run_id>/` in the card's worktree (run id `<YYYYMMDD>-<slug>-<4hex>`), briefs every reviewer
with that `run_id`, and keeps the card's record in the record folder (`record=`, the main checkout's
`ops-local/refine/<card-key>/`, beside `brief.md`):

| File | Written by | Holds |
|---|---|---|
| `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (worktree) | `persist-review.sh`, when a dispatched reviewer returns its `refract/findings/v1` object | its findings, the round, and the stamp: the agent, its `agent_id` and the transcript Claude Code wrote for it, the change it judged (`scope`: every path and blob), who edited what (`authors`) |
| `run.json` | the routed command, a stage appended as each one ends | what ran, when, at which commit, at what tier (§ 2) |
| `design.md` | the routed command, before any code, above trivial (§ 3) | the technical design `plan-critic` read |
| `review.md` | the routed command, as each reviewer returns | every stamped finding and what became of it (§ 4) |

The stamps are read where the hook writes them; nothing copies them, and no tool may write there
(the baseline settings deny `Write`/`Edit` of `ai/runs/**/reviews/**`). Each one is held to Claude
Code's own files (§ 8). Written as the run goes, never at the end: a session that dies mid-build
leaves the stages it finished. None of it is committed: the record folder travels on the
`task-briefs` branch with the brief (`task.md` § *Board comments*), and the task file is the card's
committed record. A direct run (no `card=`) writes none of the record.

**What `/task` itself writes in the record, and nothing else:**
- **before every dispatch that starts a build** (a first build, or a card back from QA): it moves
  the record a previous build left — `run.json`, `design.md`, `review.md`, `second-reader.md` — into
  `runs/<n>/` (the next free number), and appends one line to `brief.md`:
  `dispatched: <time> <head sha>` (ISO-8601 time, the worktree's `HEAD`). The first build's head is
  the fork point, on `branchFrom`: nothing of the card exists before it. Each build gets a new
  `run_id`. The routed command copies the line into `run.json` as `"dispatch": {"at", "head"}`. A
  resume (`--resume=<run-id>`, or a re-dispatch carrying `resume=1` to fix a finding) is not a new
  build: nothing moves, and the command appends to the record — new stages, new findings, a new
  `review` stage after a fix — never reopening or rewriting what is there. A resume in a NEW
  session (a parked card picked up later, a session that died) dispatches plan-critic and every
  reviewer of the current build again in that session: `card-record-gate.sh` holds the current
  build's stamps to the session that opens the PR or moves the card to review, and names the build
  session (`session:` in `brief.md`) when they are another's. An earlier build's stamps (`runs/<n>/`,
  a card back from QA) are checked against their own transcripts and need nothing re-run;
- **after the routed command returns**: the second reader (§ 7) — `second-reader.md` (the reader
  writes it), the `second-reader` stage and agent in `run.json`, and the `## second-reader` section
  of `review.md`, each finding with its outcome.

`/task` never writes another line of the record: not a stage, a reviewer, a design or another
reviewer's outcome. What the routed command did not record did not happen.

## 2. `run.json`

```json
{
  "kind": "card-run",
  "card": "ABC-123",
  "command": "add-feature",
  "tier": "T2",
  "tier_reason": "risk-tier.py: write-path — a new refund endpoint",
  "run_id": "20261220-refund-a1b2",
  "dispatch": {"at": "2026-12-20T09:30:00Z", "head": "3c4d5e6"},
  "touches": ["api", "tenant", "money"],
  "stages": [
    {"stage": "design",        "at": "2026-12-20T10:00:00Z", "head": "3c4d5e6", "by": "architect"},
    {"stage": "design-review", "at": "2026-12-20T10:15:00Z", "head": "3c4d5e6", "by": "plan-critic"},
    {"stage": "red",           "at": "2026-12-20T10:25:00Z", "head": "3c4d5e6", "cmd": "npm test -- refund.spec.ts"},
    {"stage": "build",         "at": "2026-12-20T10:30:00Z", "head": "3c4d5e6", "by": "implementer"},
    {"stage": "tests",         "at": "2026-12-20T11:20:00Z", "head": "9f8e7d6"},
    {"stage": "review",        "at": "2026-12-20T11:40:00Z", "head": "9f8e7d6"},
    {"stage": "second-reader", "at": "2026-12-20T12:05:00Z", "head": "9f8e7d6"}
  ],
  "agents": [
    {"agent": "plan-critic", "stage": "design-review"}, {"agent": "code-reviewer", "stage": "review"},
    {"agent": "test-reviewer", "stage": "review"}, {"agent": "api-reviewer", "stage": "review"},
    {"agent": "tenant-isolation-reviewer", "stage": "review"}, {"agent": "domain-model-auditor", "stage": "review"},
    {"agent": "second-reader", "stage": "second-reader"}
  ]
}
```

- **`command` and `tier`** — the routed command and one of ITS OWN tier words; any other pair is
  refused. **Trivial** is the one row that may skip the design read, and nothing else:

  | Command | Tiers | Trivial |
  |---|---|---|
  | `/add-feature` | `T0` `T1` `T2` `T3` (`tiers.json`) | `T0` — documentation or configuration that does not run, nothing else |
  | `/fix-bug` | `trivial` `standard` `heavy` (its closure-verb table) | `trivial` — one non-test file |
  | `/enhance-ui` | its scope tiers `leaf-local` `token` `wrapper-variant` `wrapper-extract` | `leaf-local` only, and never on a schema, security, tenant or money path |
  | `/refactor` | `trivial` `standard` | `trivial` — one non-test file |
  | `/optimize` | `standard` `heavy` | none |
  | `task` (built by `/task`'s own session, [`card-paths.md`](card-paths.md)) | `small` `medium` `large` | `small` — no design read and no second reader; never on a schema, security, tenant or money path |

  `tier_reason` says why in one line. A trivial card that grows a second site is promoted.
- **`run_id`** — the run folder the reviewers persisted into.
- **`touches`** — the areas the diff reaches (§ 5), at every tier (`[]` when none).
- **`stage`** — `design`, `design-review`, `build`, `tests`, `review`, `second-reader`: the first of
  each in that order, each `at` the ISO-8601 time it ended (`build`: when it started) — never later
  than now, never before the dispatch — and each `head` the worktree's `HEAD` then, on the card's
  branch between the dispatch and `HEAD`, in order. Before the `design-review` head no code is
  committed — a failing test may be (`/fix-bug` 4c writes it first) — and after the last `review`
  head nothing but the task file: a fix, a merge of `branchFrom`, a knowledge file is reviewed
  before the record closes, and appends a later `review` stage.
- **`red`** — tests first. `/fix-bug` at every tier, `/add-feature` above `T0` and every `task` path run the new tests
  red before the code, through `.claude/hooks/test-lane.sh record '<cmd>'` (it appends the run, its
  exit code and `HEAD` to the worktree's `.claude/evidence/test-runs.jsonl`), and append a `red`
  stage naming that `cmd`. The check finds a non-zero run of it between the dispatch and the stage,
  at a `HEAD` no later than the stage's; the stage is no later than `build`, and no product code is
  committed before its head. Its `cmd` names a test file of the card's diff — a command that fails
  whatever the code does (`false`) proves nothing. It may come before the design read (`/fix-bug` 4c
  writes the test first). `/enhance-ui`, `/refactor` and `/optimize` keep behaviour and have no red
  stage. A change that runs nothing — documentation and configuration only — writes
  `"red": "n-a — <reason>"` in `run.json` instead: no red stage, no regression verdict, and the
  check's PASS line names it for the person; on a change that runs code it is refused.
- **Green, on a `task` path** — it has no verifier, so the `red` stage's `cmd` is run once more through
  `test-lane.sh record` after the last commit: the check wants that run at exit 0, on the code as it ends.
- **`verdict.json`** — at `/fix-bug`'s and `/add-feature`'s tiers above the command dispatches `@verifier` in acceptance mode
  (`/fix-bug` 4e, `/add-feature` P12), and `persist-verdict.sh` writes
  `ai/runs/<run_id>/verdict.json` in the worktree. The card's record holds only with that verdict:
  `PASS`, stamped by the hook for a dispatched `verifier` of this session, and fresh — a file of the
  card changed after it judged it makes it STALE, and the command dispatches the verifier again. A
  `FAIL` stops the card before the PR and the review move; so does no verdict at all, which is what
  a project whose settings never wired `persist-verdict.sh` gets (the refresh says so loudly).
- **`agents`** — every reviewer that ran, by its exact name. A reviewer whose pack is not installed
  is written with `"verdict": "UNREVIEWED — <agent> not installed (<pack> pack)"`: the record is
  honest, and the card does not close (§ 8).

## 3. `design.md` — the technical design, before code

Above trivial, written before the first production line and read by `plan-critic` (§ 6):

| Command | `design.md` holds |
|---|---|
| `/add-feature` | the run's `design.md` (P4/P5), or `plan.md` at T1: components, interfaces, data changes, screens, who owns each write, why this shape |
| `/fix-bug` | the diagnosis and the fix: root cause, every site the similar-bugs scan found, the fix's shape, where the guard lives (the server, not only the screen), the failing test |
| `/enhance-ui` | the scope tier, the variant chosen, the files and shared pieces it changes, the states each surface keeps |
| `/refactor`, `/optimize` | the moves in order, the behaviour each keeps and the test that pins it, what is measured before and after |

It names, for each business fact the change shows or writes, the one place that fact is stored
and every reader of it (found by search) — the question the second reader asks again at the end.

## 4. `review.md` — every finding and its outcome

One `## <agent>` section per reviewer that ran, `plan-critic` and `second-reader` included. A
reviewer numbers its findings `F-1, F-2…` afresh in every round, and its stamp carries the round, so
the record names each finding **`F<round>.<n>`**: round 2's `F-1` is `F2.1`, never taken for round
1's `F1.1`. A re-review's findings are appended under the same section; earlier lines stay. Every
finding of each reviewer's latest stamp is a line of its section. Inside a section every list item
and every table row is either a finding or `- none`; prose between them is free. A finding is
`- F<round>.<n> · …`, `1. F<round>.<n> · …` or a `| F<round>.<n> | … |` row, its outcome last:

```markdown
## code-reviewer
- F1.1 · IMPORTANT · the refund guard lives only in the screen · fixed 1a2b3c4
- F1.2 · NIT · the helper repeats the sibling's rounding · decided — kept: the sibling rounds the same way
- F2.1 · IMPORTANT · is a partial refund allowed after dispatch? · asked — question 4 on the card

## test-reviewer
- none
```

Three outcomes close a finding, and nothing else does:
- **`fixed <sha>`** — a commit of the card (on its first-parent line since the first dispatch) that
  changes product code, not only tests or the task file;
- **`decided — <reason>`** — not changed, and why (a recorded rule, a precedent, a false positive with
  its proof). An IMPORTANT finding closed this way is named in the check's PASS line, for the person
  to read;
- **`asked — <where>`** — a question for the product owner, posted as `study-before-build.md` § 6 says.

A section with no finding says exactly `- none` (or `- none — <why>`). A finding with no round, one
outside a section, a list item that is neither, an id twice in one section, a line that starts with
an F-id in any other shape (a quote, a heading, a paragraph, bold), a code fence inside a section, a
stamped finding the section drops — each keeps the card open.

## 5. The review rule — one rule, every command

Under `/task`, review is not ceremony a tier may skip. Every routed command dispatches, after the
build and before it returns, **at every tier, trivial included**:

- `code-reviewer` (code-quality pack) and, above a small card (below), `test-reviewer` (testing pack);
- the reviewer of every area the diff touches (on a small card, of every risky one):

| Area (`touches`) | The diff reaches | Reviewer (pack) |
|---|---|---|
| `api` | a route, handler, controller, resolver, request or response shape | `api-reviewer` (backend) |
| `ui` | a screen, page, component, layout, style sheet | `ui-reviewer` (frontend) |
| `i18n` | a locale file or a user-facing string | `i18n-auditor` (frontend) |
| `a11y` | a rendered component: an interactive element, a form, focus, colour | `ux-reviewer` (ui-ux) where that pack is installed — `accessibility-auditor` defers to it — else `accessibility-auditor` (frontend); either one's stamp holds the area |
| `tenant` | a read or write of tenant-scoped data: a repository, a query, an entity, a cache key, a job | `tenant-isolation-reviewer` (security) |
| `schema` | an entity, migration, index or constraint | `schema-reviewer` (database) |
| `security` | authentication, permissions, sessions, tokens, crypto, secrets — the standards gate's Step 1b list | `security-auditor`, through the one `/security-audit --working-tree` run (security) |
| `money` | a wallet, payment, payout, refund, invoice, billing, balance, ledger, settlement, price | `domain-model-auditor` (business) |

Each reviewer is dispatched with the Agent tool **by its subagent_type** (the dispatch names what
ran), briefed with the card's `run_id`, and ends with its `refract/findings/v1` object, which
`persist-review.sh` stamps; its findings go into `review.md` (§ 4), each with its outcome, before the
command returns. A reviewer started by an agent of the session is read the same way, from that
agent's transcript. 

**One round, then one reader.** The whole panel reads the card **once**, in one message: `code-reviewer`,
`test-reviewer`, the reviewer of every area, and the second reader (its fixed prompt), side by side with the
walk on the running app. Every finding of that round, and of the walk, is fixed **together**, in one batch,
before anyone is dispatched again. Then **one `code-reviewer` reads the fixes**: it says of each finding
whether it is closed, and reports any wrong result a fix opens or leaves; it does not read the whole card again. It carries the rest of the panel; the reviewer of a risky area (`tenant`,
`schema`, `security`, `money`) runs again only when a fix is in its area. The verifier runs last, on the
final code, once.

- **Until a reading is clean.** An IMPORTANT finding of that reader is fixed and read again, by the same
  one reader, however small the fix; the round ends at the first reading with none. After a clean reading (or a first
  round in which nobody had an IMPORTANT finding) a last change of at most `THR-REVIEW-SIZE.small_fix_lines` lines of
  product code outside every risky area needs no reader: its tests hold it, and a `review` stage `by` "the
  session: small fix" names the head.
- **The third IMPORTANT finding in the same place stops the patching.** The piece's design is wrong, not its last
  line. Write every case it must answer in one table, choose the shape that answers them all, replace the piece,
  and test it against the table (generated cases where the inputs combine). MEASURED: on one card each fix of a
  matching rule opened the next case, 44 real faults over 13 rounds and most of a working day.
- **What is chased.** A wrong result a user can reach, or a requirement line not met, is always fixed. Anything
  else found after the first round is recorded in `review.md` as decided, with its reason.
- **A defect the card did not make** (it is on `<base>` too) is not this card's: it is listed with its proof in
  the task file for a card of its own, unless the card's own change makes it worse or cannot work without it.
- **Work the builder did is not done again.** The list of what the builder broke on purpose, and which
  test caught it, goes into the test reviewer's brief: that reviewer repeats three of them, breaks only what the
  list lacks, and runs them as one command. The app started for the walk stays up until the round ends;
  its address, logins and pictures go into the brief of whoever judges the screen, so nobody builds a
  second one. Both are what the slowest reviewers spent their time on, and the round lasts as long as its slowest.
- **Tests run twice, not after every edit:** once when the code is done, once after the batch of fixes, each time
  one command per package, the card's own checks and nothing wider ([`card-paths.md`](card-paths.md) § 7). While fixing,
  only the test of the line in hand. A reviewer reads the results in its brief and starts no suite, type check or build.

**A small card has one reviewer.** Up to `THR-REVIEW-SIZE.small_card_lines` changed lines of product code (tests,
documentation and generated files left out), `code-reviewer` reads the card alone, its brief naming every area
in `touches` (the tests' strength, the screen, the words, keyboard and contrast, the API's shape), beside the
second reader and the reviewer of each risky area. The check counts the lines itself.

Measured on seven cards under the older rule, where every fix sent the panel back: the first whole
version of the code was committed after about a quarter of the card's time. On one card three fixes of
2 to 12 lines cost four more rounds and an hour.
A project sets its own sizes in `.claude/task-flow.json`: `"reviewSize": {"smallCardLines": 150, "smallFixLines": 40, "largeCardLines": 800}`.

**An area in `touches` that no path of the card reaches** (the brief said money; the COD rule sits
in `order.financial-policy.ts`, which no money path names) has no paths to read a fix against: its
reviewer runs again after ANY code change that follows its review. List the project's own paths
(`areaPaths`, below) so a fix elsewhere keeps it.

**Read from the paths, not only declared.** The closure check derives the areas from the card's diff
(`<base>...HEAD`), test files, documentation and the task file left out (tests: `test/`, `tests/`,
`__tests__/`, `e2e/`, `*.test.*`, `*.spec.*` — a product folder named `spec/` is product code): `api`
from `controllers/`, `routes/`, `handlers/`, `endpoints/`, `resolvers/` and `*.controller.*`,
`*.route(s).*`, `*.handler.*`, `*.dto.*`, `*.resolver.*`; `schema` from `migrations/`, `entities/`,
`schema/`, `*.entity.*`, `*.sql`, `schema.prisma`; `ui` from `components/`, `pages/`, `screens/`,
`views/`, `layouts/`, `styles/`, rendered-component files and style sheets (`*.css`, `*.scss`,
`*.sass`, `*.less`); `a11y` from rendered-component files; `i18n` from `i18n/`, `locales/`, `lang/`,
`translations/` and message catalogs; `security` from `auth/`, `authn/`, `authz/`, `oauth/`,
`permissions/`, `rbac/`, `acl/`, `sessions/`, `security/`, `crypto/`, `secrets/` and file names that
say so as a word (`auth.service.ts`, `jwt.strategy.ts`, `user-permissions.ts`, `refresh-token.ts`,
`password-reset.ts`, `order-api-key.service.ts`), and every framework access guard `*.guard.*`
(`merchant-grant.guard.ts`) — a business `*.policy.ts` or a `guard` inside an ordinary name
(`order.guards.ts`, `merchant-catalog-guard.ts`) is not security; `money` from the words
in the table;
`tenant`, by default, from `repositories/`, `queries/`, `entities/`, `*.repository.*`, `*.queries.*`,
`*.query.*`, `*.entity.*`. A project names its own paths in `.claude/task-flow.json` — read as the
card's base holds it, never from the card's working tree:

```json
"areaPaths": { "tenant": ["src/orders/**", "src/payments/**"], "money": ["src/wallet/**"] },
"multiTenant": true
```

`areaPaths.<area>` REPLACES that area's default, for every area, and its globs match whatever the
case (`*financ*` reaches `FinancialBreakdown.tsx`): a project whose security lives
in `src/access/**` lists it, and the default words stop counting; `[]` switches an area off
(`"tenant": []` for a project that holds one tenant's data). A project that
says `"multiTenant": true` must list `areaPaths.tenant`: `/task` stops before the build without it
(`task.md` Phase 4), and the check refuses. An area the paths reach and `touches` leaves out fails
the card, so its reviewer runs.

A command's own reviewer tables (a lane's § Review, `/review-changes`' categories, `/fix-bug`'s
signal cascade) add to this floor and never remove from it. A reviewer that is not installed is
`UNREVIEWED(<axis>)`, never a review the builder performs itself, and the card does not close
until its pack is installed (`/setup-project --include=<pack>`).

**What the command writes into the project is written before its last review.** `/fix-bug`'s
Phase 5 knowledge (the failures index, the changelog, a changed rule) and `/add-feature`'s P12 rule
updates are committed before the final reviewers run, so they are reviewed with the code; a commit
after the last review stage is refused. The feature record goes into `record=` under `/task`, never
into the project.

## 6. The design read — `plan-critic`, before code

Under `/task`, above trivial, `plan-critic` (delivery pack) reads `design.md` (and the plan and
acceptance contract where the command writes them) before the first production line, at every
tier, beside the person's own gate at T3 and never instead of it. Briefed with the card's
`run_id`, its output is stamped like any reviewer's. Its findings go into `review.md` under
`## plan-critic`; an IMPORTANT one is fixed in the design, decided or asked before the build starts.
No code is committed before the `design-review` stage's head; a failing test may be. Trivial is the
only tier that skips it (§ 2).

Without the delivery pack there is no `plan-critic`: `/task` stops before dispatching and says the
install is stale (`task.md` Phase 4).

## 7. The second reader

In the first round, beside the panel (§ 5), one reader who did not build the card is dispatched (by
the routed command under `/task`; by `/task` itself when the command returned without it), with
the fixed prompt in [`second-reader-build.md`](second-reader-build.md), filled only with the card's
paths and `run_id` — never narrowed, never with the builder's account. The builder ticks each
requirement line; the second reader checks it. It writes `second-reader.md` into the record folder
(through its shell: it holds no Write tool) — a line for each check A1–A3 and B1–B7, one check per
line (a finding citing it, or `- <check> · none — <what was read>`), every finding as `- F<n> · …`
and nowhere else, no code fence, and last `checked: A1-A3, B1-B7 · findings: <n>` with n its F-line
count — and ends with its `refract/findings/v1` object, lens `second-reader`, which
`persist-review.sh` stamps. The F-ids of `second-reader.md` are exactly the stamped ones; in
`review.md` they are `F<round>.<n>` under `## second-reader`.

**A second-reader finding is fixed with the round's others, by the routed command, never by `/task`.** When
`/task` dispatched the reader after the command returned, it resumes the command with the Skill tool,
`--resume=<run-id>` where the command takes it, else a re-dispatch in the kept worktree carrying the
findings and `resume=1`. The reader is not asked again: the reader of the fixes (§ 5) judges them. A
finding not fixed is `decided — <reason>` or `asked — <where>`, written by `/task`.

## 8. What the closure check refuses

Run it from the main checkout (or the global copy), never from the card's worktree — a copy inside
the worktree is refused unless it is byte for byte the one the card's base holds:

`python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>`

`--record-only` beside a project's own closure check, which reads the list. `<base>` is the
merge-base of the card's `HEAD` and `branchFrom` (read from the project's config as the remote
holds it; absent, the remote's default branch — `git ls-remote --symref <remote> HEAD`; a bare
`main` means `<remote>/main`); the PASS line prints the sha it used. `git fetch` first: a card built
over hours, while the remote moved, is refused until the clone holds the remote's tip. A record folder without `--diff` is a usage error
(exit 2). It exits 1 when:

- the folder has no `run.json` — the routed command wrote no record: the card was built outside
  it, or the installed command predates the record;
- `command` is not a routed build command, or `tier` is not one of its own tiers (§ 2); `run_id`,
  `tier_reason` or `touches` is missing;
- the worktree is not on `brief.md`'s `branch:`, `--diff` is not the card's base, the `branchFrom`
  ref holds one of the card's own commits (moved onto the card), or the card's diff is empty;
- `brief.md` has no `dispatched:` line (outside a code fence) with an ISO-8601 time; `run.json`'s
  `dispatch` is not its last one; the first dispatch head is not on `branchFrom` (the card had code
  before it was dispatched), unless that code is older than the day this check was added to the
  project (an older card back from the tester: its whole diff is still reviewed); a later one does not follow it; an earlier build named by a dispatch
  line has no `runs/<n>/run.json` of that dispatch, committed code before its design read, or has no
  `plan-critic` stamp of its own run; `runs/` exists with one dispatch;
- a stage is missing, untimed, later than now, earlier than the dispatch or than the stage before
  it, names no `head` on the card's branch, or code lies before the `design-review` head, or
  anything but the task file after the last `review` head (merges read against their first parent);
- `review.md`, `second-reader.md` or (above trivial) `design.md` is missing or empty;
- the paths reach an area `touches` leaves out, or the tier is not what the paths allow (§ 2);
- `/fix-bug` (every tier) or `/add-feature` (above `T0`) has no `red` stage, its `cmd` has no
  non-zero run in `.claude/evidence/test-runs.jsonl` between the dispatch and the stage, the stage
  is after `build`, or product code was committed before its head;
- at those tiers, `ai/runs/<run_id>/verdict.json` is missing, is not an acceptance verdict stamped
  by `persist-verdict.sh` for a dispatched `verifier` (held to its transcript and the session like
  a reviewer's stamp), does not say `PASS`, or is STALE;
- a required reviewer is not in `agents`, is `UNREVIEWED`, or has no stamp in
  `ai/runs/<run_id>/reviews/` that a dispatched reviewer produced: `stamped_by: persist-review.sh`,
  the signer not among the stamp's `authors`, and `signer.transcript` Claude Code's own
  `projects/<session>/subagents/agent-<agent_id>.jsonl` under the Claude Code config root (never
  one under a temp folder or the card's worktree), whose `.meta.json` names the agent and `finished`,
  whose dispatcher — the session, or the agent named by `parentAgentId` — launched it with that
  tool-use id and that `subagent_type`, whose last `refract/findings/v1` object is the stamp's run,
  lens and findings, and whose session never executed `persist-review`/`persist-verdict` — at a
  command position: a heredoc body, a quoted string, an `echo`, a commit message, a `grep` or the
  read-only `refract_records.py scope` runs nothing and is fine;
- a reviewer briefed with the run ended without its `refract/findings/v1` object: `persist-review.sh`
  wrote `reviews/<agent>.no-findings.json` and told the session, and the check says "reviewer X
  returned no findings object — dispatch it again" until a later dispatch of it returns one;
- a reviewer's stamp is stale — a file of the card changed since it judged it, or was never in its
  scope — and the carry rule above does not cover it (`plan-critic`, which read before the code,
  excepted);
- `review.md` lacks a reviewer's section or breaks § 4; a stamped finding of the latest round is not
  in it; a finding has no outcome; a `fixed <sha>` is no commit of the card or changes only tests or
  the task file;
- the second reader has no stamp, missed a check, wrote two on one line, miscounted, hid a finding
  in prose, or lists other F-ids than its stamp.

The base is checked against the real remote (`git ls-remote`): a base the remote does not hold is
refused, an unreachable remote is refused, and the PASS line prints the base, the remote's tip and
the config root the transcripts were read from.

**HONEST LIMITS.** This check is built against sessions that skip the team, not against a session
that sets out to fabricate evidence. It reads what git and Claude Code's own files say; it cannot
prove a reviewer read well — that is the second reader's job (§ 7), and the person's at the merge.
Every remaining route needs deliberate fabrication, and is closed by running the check from the
gate hook rather than from the session (`hook-changes.proposed.md`, awaiting the owner):
- **the session runs the check itself**, so it chooses the environment: a fabricated set of Claude
  Code files outside the temp dirs and the worktree, or written under the real config root where
  the shipped sandbox is off, passes. The gate hook runs with Claude Code's own config root and the
  hook input's `session_id`, and requires every stamp to come from that session;
- **a reviewer briefed to return dictated JSON** gets a genuine stamp of a review that did not
  happen; the fix is a brief lint in the judge guard (a hook change);
- **the engine run through an indirection** (`P=persist-review; … $P`, `eval`, a script file,
  `env A=1 python3 …`) is not seen by the scan, which reads only the commands a shell line runs at a
  command position;
- **a run reviewer asked a side question** later in the card (no findings object in its answer)
  leaves a `no-findings` record, and the card is refused until that reviewer is dispatched once more
  and returns its object — a re-run, never a wrong pass;
- **earlier rounds' findings** are read from `review.md` only, since the hook keeps a reviewer's
  latest round;
- **the red run is a line of a log file**: `test-runs.jsonl` is written by `test-lane.sh`, not by
  a hook Claude Code runs, so a session set on fabricating could append one; the verifier, which
  copies that record into its verdict and is checked against its own transcript, is the second
  witness;
- **a fix outside an area's paths, on a card whose other paths do reach it**, re-runs
  `code-reviewer` only: areas are read from paths, so a project lists its own (`areaPaths`).

A flag the check does not know is refused (exit 2), and `--version` prints
`requirements-check record <n>`, so an older copy, which dropped flags and passed, is caught by
`/task` before it is trusted (`task.md` Phase 4).
