---
purpose: The record every command /task routes a card to writes into the card's record folder (run.json, design.md, review.md, unchanged copies of the reviewers' stamped output), the one review rule and the one design read under /task, what /task itself adds, and what the closure check refuses — so a card built outside its command, reviewed by nobody, or on an earlier build's record, cannot close.
---

# The card's run record — what ran, proved by files

MEASURED on a project that ran `/task` daily for a month, from its session transcripts: 0 of 22 card runs reached the
command `/task` routes to (`/add-feature`, `/fix-bug`, `/do`), 0 of 238 card-building agents did,
no architect or plan critic ever read a design, a second reader ran on 2 cards in 21, and every
card still closed. The session built the card itself, and the closing checks read only the
requirement list, which a hand build ticks as easily as a routed one. Then, once a record was
required, an adversarial reviewer wrote one by hand for a card nobody reviewed, and it passed: a
verdict file a builder can write proves nothing. So the record now rests on what the builder
cannot write: each reviewer's own output as the SubagentStop hook stamps it, and git.

## 1. Who writes what, and where

Under `/task` (a dispatch carrying `card=` and `record=`), the command `/task` routed the card to —
`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor` or `/optimize` — opens a run folder
`ai/runs/<run_id>/` in the card's worktree (run id `<YYYYMMDD>-<slug>-<4hex>`), briefs every reviewer
with that `run_id`, and keeps the card's record in the record folder (`record=`, the main checkout's
`ops-local/refine/<card-key>/`, beside `brief.md`):

| File | Written by | Holds |
|---|---|---|
| `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (worktree) | `persist-review.sh`, when the reviewer itself returns its `refract/findings/v1` object | its findings, stamped: the agent that signed (`signer.agent_type`, `agent_id`), the change it judged (`scope`: every path and blob), who edited what (`authors`) |
| `review-<agent>-<lens>.json` (record) | the routed command, with `cp` | an unchanged copy of the stamped file, so the record outlives the worktree |
| `run.json` | the routed command, a stage appended as each one ends | what ran, when, at which commit, at what tier (§ 2) |
| `design.md` | the routed command, before any code, above trivial (§ 3) | the technical design `plan-critic` read |
| `review.md` | the routed command, as each reviewer returns | every stamped finding and what became of it (§ 4) |

No tool writes a stamped review or its copy: the baseline settings deny `Write`/`Edit` of
`ai/runs/**/reviews/**` and of `ops-local/refine/**/review-*.json`, and the closure check compares
each copy to its stamped source byte for byte (as JSON). Written as the run goes, never at the end:
a session that dies mid-build leaves the stages it finished. None of it is committed: the record
folder travels on the `task-briefs` branch with the brief (`task.md` § *Board comments*); the task
file is the card's committed record. A direct run (no `card=`) writes none of the record.

**What `/task` itself writes in the record, and nothing else:**
- **before every dispatch that starts a build** (a first build, or a card back from QA): it moves
  the record a previous build left — `run.json`, `design.md`, `review.md`, `review-*.json`,
  `second-reader.md` — into `runs/<n>/` (the next free number), and appends one line to
  `brief.md`: `dispatched: <time> <head sha>` (ISO-8601 time, the worktree's `HEAD`). A first
  build's dispatch head is the fork point from `branchFrom`: nothing of the card exists before it.
  The routed command copies both into `run.json` as `"dispatch": {"at", "head"}`. A resume
  (`--resume=<run-id>`, or a re-dispatch carrying `resume=1` to fix a finding) is not a new build:
  nothing moves, and the command appends to the record — new stages, new findings, a new `review`
  stage after a fix — never reopening or rewriting what is there;
- **after the routed command returns**: the second reader (§ 7) — its stamped output and its copy,
  `second-reader.md`, the `second-reader` stage and agent in `run.json`, and the `## second-reader`
  section of `review.md`, each finding with its outcome.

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

  `tier_reason` says why in one line. A trivial card that grows a second site is promoted.
- **`run_id`** — the run folder the reviewers persisted into; their stamped output is read there.
- **`touches`** — the areas the diff reaches (§ 5), at every tier (`[]` when none).
- **`stage`** — `design`, `design-review`, `build`, `tests`, `review`, `second-reader`: the first of
  each in that order, each `at` the ISO-8601 time it ended (`build`: when it started) — never later
  than now, never before the dispatch — and each `head` the worktree's `HEAD` then, every head on
  the card's branch between the dispatch and `HEAD`, in order. No product commit lies between the
  dispatch and the `design-review` head (the design is read before code), and none after the last
  `review` head: a fix after the review is reviewed again, and appends a later `review` stage.
  Only the task file may be committed after it.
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

One `## <agent>` section per reviewer that ran, `plan-critic` and `second-reader` included. Every
finding of a reviewer's stamped output (`F-1` read as `F1`) is a line of its section. Inside a
section every list item and every table row is either a finding or `- none`; prose between them is
free. A finding is `- F<n> · …`, `1. F<n> · …` or a `| F<n> | … |` row, its outcome last:

```markdown
## code-reviewer
- F1 · IMPORTANT · the refund guard lives only in the screen · fixed 1a2b3c4
- F2 · NIT · the helper repeats the sibling's rounding · decided — kept: the sibling rounds the same way
- F3 · IMPORTANT · is a partial refund allowed after dispatch? · asked — question 4 on the card

## test-reviewer
- none
```

Three outcomes close a finding, and nothing else does:
- **`fixed <sha>`** — a commit of the card that changes product code (not only tests or the task file);
- **`decided — <reason>`** — not changed, and why (a recorded rule, a precedent, a false positive with
  its proof). An IMPORTANT finding closed this way is named in the check's PASS line, for the person
  to read;
- **`asked — <where>`** — a question for the product owner, posted as `study-before-build.md` § 6 says.

A section with no finding says exactly `- none` (or `- none — <why>`). A finding outside a section,
a list item that is neither, an F-id twice in one section, a line that starts with an F-id in any
other shape (a quote, a heading, a paragraph, bold), a code fence inside a section, a stamped
finding the section drops — each keeps the card open.

## 5. The review rule — one rule, every command

Under `/task`, review is not ceremony a tier may skip. Every routed command dispatches, after the
build and before it returns, **at every tier, trivial included**:

- `code-reviewer` (code-quality pack) and `test-reviewer` (testing pack);
- the reviewer of every area the diff touches:

| Area (`touches`) | The diff reaches | Reviewer (pack) |
|---|---|---|
| `api` | a route, handler, controller, resolver, request or response shape | `api-reviewer` (backend) |
| `ui` | a screen, page, component, layout, style sheet | `ui-reviewer` (frontend) |
| `i18n` | a locale file or a user-facing string | `i18n-auditor` (frontend) |
| `a11y` | a rendered component: an interactive element, a form, focus, colour | `accessibility-auditor` (frontend) |
| `tenant` | a read or write of tenant-scoped data: a repository, a query, an entity, a cache key, a job | `tenant-isolation-reviewer` (security) |
| `schema` | an entity, migration, index or constraint | `schema-reviewer` (database) |
| `security` | auth, permissions, guards, policies, crypto, secrets — the standards gate's Step 1b list | `security-auditor`, through the one `/security-audit --working-tree` run (security) |
| `money` | a wallet, payment, payout, refund, invoice, billing, balance, ledger, settlement, price | `domain-model-auditor` (business) |

Each reviewer is briefed with the card's `run_id` and ends with its `refract/findings/v1` object, so
`persist-review.sh` stamps it. Its findings go into `review.md` (§ 4), each with its outcome, and its
stamped file is copied into the record, before the command returns.

**Read from the paths, not only declared.** The closure check derives the areas from `git -C
<worktree> diff --name-only <base>...HEAD`, test files left out (`test/`, `tests/`, `__tests__/`,
`e2e/`, `*.test.*`, `*.spec.*` — a product folder named `spec/` is product code): `api` from
`controllers/`, `routes/`, `handlers/`, `endpoints/`, `resolvers/` and `*.controller.*`,
`*.route(s).*`, `*.handler.*`, `*.dto.*`, `*.resolver.*`; `schema` from `migrations/`, `entities/`,
`schema/`, `*.entity.*`, `*.sql`, `schema.prisma`; `ui` from `components/`, `pages/`, `screens/`,
`views/`, `layouts/`, `styles/`, rendered-component files and style sheets (`*.css`, `*.scss`,
`*.sass`, `*.less`); `a11y` from rendered-component files; `i18n` from `i18n/`, `locales/`, `lang/`,
`translations/` and message catalogs; `security` from `auth/`, `permissions/`, `guards/`,
`security/`, `crypto/`, `policies/` and files named for them; `money` from the words in the table;
`tenant`, by default, from `repositories/`, `queries/`, `entities/`, `*.repository.*`,
`*.queries.*`, `*.query.*`, `*.entity.*`. A project names its own paths in `.claude/task-flow.json`:

```json
"areaPaths": { "tenant": ["src/orders/**", "src/payments/**"], "money": ["src/wallet/**"] },
"multiTenant": true
```

`"tenant": []` switches the default off for a project that holds one tenant's data. A project that
says `"multiTenant": true` must list `areaPaths.tenant`: `/task` stops before the build without it
(`task.md` Phase 4), and the check refuses. An area the paths reach and `touches` leaves out fails
the card, so its reviewer runs.

A command's own reviewer tables (a lane's § Review, `/review-changes`' categories, `/fix-bug`'s
signal cascade) add to this floor and never remove from it. A reviewer that is not installed is
`UNREVIEWED(<axis>)`, never a review the builder performs itself, and the card does not close
until its pack is installed (`/setup-project --include=<pack>`).

## 6. The design read — `plan-critic`, before code

Under `/task`, above trivial, `plan-critic` (delivery pack) reads `design.md` (and the plan and
acceptance contract where the command writes them) before the first production line, at every
tier, beside the person's own gate at T3 and never instead of it. Briefed with the card's
`run_id`, its output is stamped like any reviewer's. Its findings go into `review.md` under
`## plan-critic`; an IMPORTANT one is fixed in the design, decided or asked before the build starts.
No product commit lies before the `design-review` stage's head. Trivial is the only tier that
skips it (§ 2).

Without the delivery pack there is no `plan-critic`: `/task` stops before dispatching and says the
install is stale (`task.md` Phase 4).

## 7. The second reader

After the routed command returns, `/task` dispatches one reader who did not build the card, with
the fixed prompt in [`second-reader-build.md`](second-reader-build.md), filled only with the card's
paths and `run_id` — never narrowed, never with the builder's account. The builder ticks each
requirement line; the second reader checks it. It writes `second-reader.md` into the record folder
— a line for each check A1–A3 and B1–B7, one check per line (a finding citing it, or
`- <check> · none — <what was read>`), every finding as `- F<n> · …` and nowhere else, no code
fence, and last `checked: A1-A3, B1-B7 · findings: <n>` with n its F-line count — and ends with its
`refract/findings/v1` object, lens `second-reader`, which `persist-review.sh` stamps. The F-ids of
`second-reader.md` are exactly the stamped ones. `/task` copies the stamped file into the record
and every `F<n>` into `review.md` under `## second-reader`.

**A second-reader finding is fixed by the routed command, never by `/task`.** `/task` resumes the
command with the Skill tool — `--resume=<run-id>` where the command takes it, else a re-dispatch in
the kept worktree carrying the finding and `resume=1` — and the command fixes, commits, re-runs its
reviewers on the fix (a later `review` stage, fresh stamps) and reports the sha; `/task` then
writes `fixed <sha>` on that line. A finding not fixed is `decided — <reason>` or `asked — <where>`,
written by `/task`.

## 8. What the closure check refuses

`python3 .claude/scripts/requirements-check.py <record folder> --diff=<the card's base> --worktree=<card worktree>`
(`~/.claude/scripts/` where the project has no copy; `--record-only` beside a project's own
closure check, which reads the list). The base is the merge-base of the card's `HEAD` and
`branchFrom`; a record folder without `--diff` is a usage error (exit 2). It exits 1 when:

- the folder has no `run.json` — the routed command wrote no record: the card was built outside
  it, or the installed command predates the record;
- `command` is not a routed build command, or `tier` is not one of its own tiers (§ 2); `run_id`,
  `tier_reason` or `touches` is missing;
- the worktree is not on `brief.md`'s `branch:`, the base is not the card's merge-base, or the
  card's diff is empty;
- `brief.md` has no `dispatched:` line (outside a code fence) with an ISO-8601 time; `run.json`'s
  `dispatch` is not its last one; the dispatch head is no commit, not an ancestor of `HEAD`, or —
  on a first build — not the fork point;
- a stage is missing, untimed, later than now, earlier than the dispatch or than the stage before
  it, names no `head` on the card's branch, or a product commit lies before the `design-review`
  head or after the last `review` head (merges read against their first parent);
- `review.md`, `second-reader.md` or (above trivial) `design.md` is missing or empty;
- the paths reach an area `touches` leaves out, or the tier is not what the paths allow (§ 2);
- a required reviewer is not in `agents`, is `UNREVIEWED`, or has no stamped output in
  `ai/runs/<run_id>/reviews/` signed by it (`signer.agent_type`, `agent_id`, `stamped_by:
  persist-review.sh`), not edited by it, judging today's change (the stamp's scope matches the tree,
  task file aside; `plan-critic`, which read the design before code, excepted), with an unchanged
  copy in the record; a stamped finding is not in `review.md`;
- `review.md` lacks a reviewer's section or breaks § 4; a finding has no outcome; a `fixed <sha>` is
  no commit of the card or changes only tests or the task file;
- the second reader has no stamped output, missed a check, wrote two on one line, miscounted, hid
  a finding in prose, or lists other F-ids than its stamp.

The check reads what the record and git say; it cannot prove a reviewer read well. That is the
second reader's job (§ 7), and the person's at the merge. Its limits are the stamp's: the hook
records who signed and what was judged, and a builder that writes a stamped file through a shell
construct the tool denials do not see is not stopped here (`refract_records.py` § HONEST LIMITS). A
flag it does not know is refused (exit 2), and `--version` prints `requirements-check record <n>`,
so an older copy, which dropped flags and passed, is caught by `/task` before it is trusted
(`task.md` Phase 4).
