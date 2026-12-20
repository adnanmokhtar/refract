---
purpose: The record every command /task routes a card to writes into the card's record folder (run.json, design.md, review.md, the reviewers' verdicts), the one review rule and the one design read under /task, what /task itself adds, and what the closure check refuses — so a card built outside its command, with a stage skipped, or on an earlier build's record, cannot close.
---

# The card's run record — what ran, proved by files

MEASURED on a project that ran `/task` daily for a month, from its session transcripts: 0 of 22 card runs reached the
command `/task` routes to (`/add-feature`, `/fix-bug`, `/do`), 0 of 238 card-building agents did,
no architect or plan critic ever read a design, a second reader ran on 2 cards in 21, and every
card still closed. The session built the card itself, and the closing checks read only the
requirement list, which a hand build ticks as easily as a routed one. A sentence saying "dispatch
it" changed nothing. This file is what makes the chain checkable: the routed command leaves a
record of every stage it ran and every reviewer it dispatched, and the closure check
(`requirements-check.py`) refuses a card whose record is missing, short, or an earlier build's.

## 1. Who writes it, and where

Under `/task` (a dispatch carrying `card=` and `record=`), the command `/task` routed the card to —
`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor` or `/optimize` — writes into the record
folder (`record=`, the main checkout's `ops-local/refine/<card-key>/`, beside `brief.md`):

| File | Written | Holds |
|---|---|---|
| `run.json` | at the run's start, a stage appended as each one ends | what ran, when, at what tier, by whom (§ 2) |
| `design.md` | before any code, above trivial (§ 3) | the technical design `plan-critic` read |
| `review-<agent>.json` | as each reviewer returns, one per reviewer | that reviewer's own verdict, naming the agent |
| `review.md` | as each reviewer returns | every finding of every reviewer and what became of it (§ 4) |

Written as the run goes, never at the end: a session that dies mid-build leaves the stages it
finished. None of it is committed: the folder travels on the `task-briefs` branch with the brief
(`task.md` § *Board comments*). A direct run (no `card=`) writes none of it; its run folder is its record.

**What `/task` itself writes in the record, and nothing else:**
- **before every dispatch that starts a build** (a first build, or a card back from QA): it moves
  the record a previous build left — `run.json`, `design.md`, `review.md`, `review-*.json`,
  `second-reader.md` — into `runs/<n>/` (the next free number), and appends one line to
  `brief.md`: `dispatched: <time> <head sha>` (ISO-8601 time, the worktree's `HEAD`). The routed
  command copies both into `run.json` as `"dispatch": {"at", "head"}`. A resume
  (`--resume=<run-id>`, or a re-dispatch carrying `resume=1` to fix a finding) is not a new build:
  nothing moves, and the command appends to the record — new stages, new findings, a new `review`
  stage after a fix — never reopening or rewriting what is there;
- **after the routed command returns**: the second reader (§ 7) — `second-reader.md` (the reader
  writes it), the `second-reader` stage and agent in `run.json`, and the `## second-reader` section
  of `review.md`, each finding copied with its outcome.

`/task` never writes another line of the record: not a stage, a reviewer, a verdict, a design or
another reviewer's outcome. What the routed command did not record did not happen.

## 2. `run.json`

```json
{
  "kind": "card-run",
  "card": "ABC-123",
  "command": "add-feature",
  "tier": "T2",
  "tier_reason": "risk-tier.py: write-path — a new refund endpoint",
  "dispatch": {"at": "2026-12-20T09:30:00Z", "head": "3c4d5e6"},
  "touches": ["api", "tenant"],
  "stages": [
    {"stage": "design",        "at": "2026-12-20T10:00:00Z", "by": "architect", "file": "design.md"},
    {"stage": "design-review", "at": "2026-12-20T10:15:00Z", "by": "plan-critic"},
    {"stage": "build",         "at": "2026-12-20T10:30:00Z", "by": "implementer"},
    {"stage": "tests",         "at": "2026-12-20T11:20:00Z"},
    {"stage": "review",        "at": "2026-12-20T11:40:00Z", "file": "review.md"},
    {"stage": "second-reader", "at": "2026-12-20T12:05:00Z", "file": "second-reader.md"}
  ],
  "agents": [
    {"agent": "plan-critic",   "stage": "design-review", "verdict": "review-plan-critic.json"},
    {"agent": "code-reviewer", "stage": "review",        "verdict": "review-code-reviewer.json"},
    {"agent": "test-reviewer", "stage": "review",        "verdict": "review-test-reviewer.json"},
    {"agent": "api-reviewer",  "stage": "review",        "verdict": "review-api-reviewer.json"},
    {"agent": "tenant-isolation-reviewer", "stage": "review", "verdict": "review-tenant-isolation-reviewer.json"},
    {"agent": "second-reader", "stage": "second-reader", "verdict": "second-reader.md"}
  ]
}
```

- **`command` and `tier`** — the routed command and one of ITS OWN tier words; any other pair is
  refused. **Trivial** is the one row that may skip the design read, and nothing else:

  | Command | Tiers | Trivial |
  |---|---|---|
  | `/add-feature` | `T0` `T1` `T2` `T3` (`tiers.json`) | `T0` |
  | `/fix-bug` | `trivial` `standard` `heavy` (its closure-verb table) | `trivial` — one site, one line, the cause plain |
  | `/enhance-ui` | its scope tiers `leaf-local` `token` `wrapper-variant` `wrapper-extract` | `leaf-local` only |
  | `/refactor` | `trivial` `standard` | `trivial` — one `rename` or `inline` in one file |
  | `/optimize` | `standard` `heavy` | none |

  `tier_reason` says why in one line. A trivial card that grows a second site is promoted, and its
  record says so.
- **`touches`** — the areas the diff reaches (§ 5), read from the diff, at every tier (`[]` when none).
- **`stage`** — `design`, `design-review`, `build`, `tests`, `review`, `second-reader`, the first
  of each in that order, each `at` the ISO-8601 time it ended (`build`: when it started), none
  before the dispatch. A fix after the review appends a later `review` stage: no commit but the
  task file's may come after the last one.
- **`verdict`** — `review-<agent>.json`, in the record folder, a relative path: the reviewer's own
  output, copied there as it returns (the run folder and the worktree go away; the record stays),
  as JSON — `{"agent": "<agent>", "verdict": "PASS | CONCERNS | FAIL", "findings": [{"id": "F1", …}]}`
  (`F-1` is read as `F1`). Every id in it is a line of that agent's section of `review.md` (§ 4):
  a finding the reviewer reported cannot be dropped between its verdict and the record.
  One rule everywhere; the only other name is the second reader's `second-reader.md`. A reviewer
  whose pack is not installed is written `"verdict": "UNREVIEWED — <agent> not installed (<pack> pack)"`:
  the record is honest, and the card does not close (§ 8).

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

One `## <agent>` section per reviewer that ran, `plan-critic` and `second-reader` included. Inside
a section every list item and every table row is either a finding or `- none`; prose between them
is free. A finding is `- F<n> · …`, `1. F<n> · …` or a `| F<n> | … |` row, its outcome last:

```markdown
## code-reviewer — review-code-reviewer.json
- F1 · IMPORTANT · the refund guard lives only in the screen · fixed 1a2b3c4
- F2 · NIT · the helper repeats the sibling's rounding · decided — kept: the sibling rounds the same way
- F3 · IMPORTANT · is a partial refund allowed after dispatch? · asked — question 4 on the card

## test-reviewer — review-test-reviewer.json
- none
```

Three outcomes close a finding, and nothing else does:
- **`fixed <sha>`** — the commit that fixed it;
- **`decided — <reason>`** — not changed, and why (a recorded rule, a precedent, a false positive with its proof);
- **`asked — <where>`** — a question for the product owner, posted as `study-before-build.md` § 6 says.

A section with no finding says exactly `- none` (or `- none — <why>`). A finding outside a section,
a list item that is neither, an F-id twice in one section, a line that starts with an F-id in any
other shape (a quote, a heading, a paragraph, bold), a code fence inside a section, a reported
finding later dropped — each keeps the card open. With `--diff`, every `fixed <sha>` is a commit of
the card (`<branchFrom>..HEAD`).

## 5. The review rule — one rule, every command

Under `/task`, review is not ceremony a tier may skip. Every routed command dispatches, after the
build and before it returns, **at every tier, trivial included**:

- `code-reviewer` (code-quality pack) and `test-reviewer` (testing pack);
- the reviewer of every area the diff touches:

| Area (`touches`) | The diff reaches | Reviewer (pack) |
|---|---|---|
| `api` | a route, handler, controller, resolver, request or response shape | `api-reviewer` (backend) |
| `ui` | a screen, page, component, layout or style | `ui-reviewer` (frontend) |
| `i18n` | a locale file or a user-facing string | `i18n-auditor` (frontend) |
| `a11y` | a rendered component: an interactive element, a form, focus, colour | `accessibility-auditor` (frontend) |
| `tenant` | a read or write of tenant-scoped data, a cache key or a job, in a multi-tenant project | `tenant-isolation-reviewer` (security) |
| `schema` | an entity, migration, index or constraint | `schema-reviewer` (database) |
| `security` | auth, permissions, guards, policies, crypto, secrets — the standards gate's Step 1b list | `security-auditor`, through the one `/security-audit --working-tree` run (security) |

**Read from the paths, not only declared.** `requirements-check.py --diff=<branchFrom>
--worktree=<the card's worktree>` derives the areas from `git -C <worktree> diff --name-only
<branchFrom>...HEAD`, test files left out (the worktree must be on `brief.md`'s `branch:` and the
diff must list a file — the main checkout derives nothing): `api` from
`controllers/`, `routes/`, `handlers/`, `endpoints/`, `resolvers/` and `*.controller.*`,
`*.route(s).*`, `*.handler.*`, `*.dto.*`, `*.resolver.*`; `schema` from `migrations/`,
`entities/`, `schema/`, `*.entity.*`, `*.sql`, `schema.prisma`; `ui` from `components/`, `pages/`,
`screens/`, `views/`, `layouts/` and rendered-component files; `a11y` from rendered-component
files; `i18n` from `i18n/`, `locales/`, `lang/`, `translations/` and message catalogs; `security`
from `auth/`, `permissions/`, `guards/`, `security/`, `crypto/`, `policies/` and files named for
them. What a path cannot tell — which tables are tenant-scoped, which files move money — the
project lists in `.claude/task-flow.json`, as globs per area:

```json
"areaPaths": { "tenant": ["src/orders/**", "src/payments/**"], "security": ["src/wallet/**"] }
```

An area the paths reach and `touches` leaves out fails the card, so its reviewer runs. The paths
also hold the tier to its word: a `trivial` `/fix-bug` or `/refactor` changes one non-test file, and
a `T0` `/add-feature` or a `leaf-local` `/enhance-ui` reaches no schema, security or tenant path.

A command's own reviewer tables (a lane's § Review, `/review-changes`' categories, `/fix-bug`'s
signal cascade) add to this floor and never remove from it. A reviewer that is not installed is
`UNREVIEWED(<axis>)`, never a review the builder performs itself, and the card does not close
until its pack is installed (`/setup-project --include=<pack>`). Each reviewer's verdict is copied
to `review-<agent>.json` and its findings go into `review.md` (§ 4), each with its outcome, before
the command returns.

## 6. The design read — `plan-critic`, before code

Under `/task`, above trivial, `plan-critic` (delivery pack) reads `design.md` (and the plan and
acceptance contract where the command writes them) before the first production line, at every
tier, beside the person's own gate at T3 and never instead of it. Its findings go into `review.md`
under `## plan-critic`; an IMPORTANT one is fixed in the design, decided or asked before the build
starts, and the `design-review` stage is timed before `build`. A command with no run folder hands
it the record folder's `design.md` and `brief.md` in place of `ai/runs/<run-id>/`. Trivial is the
only tier that skips it (§ 2).

Without the delivery pack there is no `plan-critic`: `/task` stops before dispatching and says the
install is stale (`task.md` Phase 4).

## 7. The second reader

After the routed command returns, `/task` dispatches one reader who did not build the card, with
the fixed prompt in [`second-reader-build.md`](second-reader-build.md), filled only with the card's
paths — never narrowed, never with the builder's account. The builder ticks each requirement line;
the second reader checks it. It writes `second-reader.md` into the record folder: a line for each
check A1–A3 and B1–B7 (a finding citing it, or `- <check> · none — <what was read>`), every finding
as `- F<n> · …`, no code fence, and last `checked: A1-A3, B1-B7 · findings: <n>` with n its F-line
count. `/task` copies every `F<n>` of it into `review.md` under `## second-reader`.

**A second-reader finding is fixed by the routed command, never by `/task`.** `/task` resumes the
command with the Skill tool — `--resume=<run-id>` where the command takes it, else a re-dispatch in
the kept worktree carrying the finding and `resume=1` — and the command fixes, commits, re-runs its
review on the fix (a later `review` stage) and reports the sha;
`/task` then writes `fixed <sha>` on that line. A finding not fixed is `decided — <reason>` or
`asked — <where>`, written by `/task`. Nothing else in the record is `/task`'s.

## 8. What the closure check refuses

`python3 .claude/scripts/requirements-check.py <record folder> --diff=<branchFrom> --worktree=<card worktree>`
(`~/.claude/scripts/` where the project has no copy; `--record-only` beside a project's own
closure check, which reads the list) exits 1 when:

- the folder has no `run.json` — the routed command wrote no record: the card was built outside
  it, or the installed command predates the record;
- `command` is not a routed build command, or `tier` is not one of that command's own tiers (§ 2);
  `tier_reason` or `touches` is missing;
- `brief.md` has no `dispatched:` line (outside a code fence) with an ISO-8601 time, or
  `run.json`'s `dispatch` is not its last one — the record is an earlier build's;
- a stage is missing, untimed, earlier than the dispatch or than the stage before it;
- `review.md`, `second-reader.md` or (above trivial) `design.md` is missing or empty;
- a required reviewer is not in `agents` (exact name), is `UNREVIEWED`, or its verdict is not a
  `review-<agent>.json` of § 2's shape; a finding of the verdict is not in `review.md`;
- `review.md` lacks a reviewer's section or breaks § 4; a finding has no outcome; the reader missed
  a check, miscounted, or one of its findings is not in `## second-reader`;
- with `--diff`: the worktree is not the card's or holds no change; an area the paths reach is not
  in `touches`; the tier is not what the paths allow; a `fixed <sha>` is no commit of the card; a
  commit other than the task file's comes after the last `review` stage.

The check reads what the record says ran; it cannot prove a reviewer read well. That is the second
reader's job (§ 7), and the person's at the merge. A flag it does not know is refused (exit 2), and
`--version` prints `requirements-check record <n>`, so an older copy of the script, which dropped
flags and passed, is caught by `/task` before it is trusted (`task.md` Phase 4).
