---
purpose: The record every command /task routes a card to writes into the card's record folder (run.json, design.md, review.md), the one review rule and the one design read under /task, and what the closure check refuses — so a card built outside its command, or with a stage skipped, cannot close.
---

# The card's run record — what ran, proved by files

MEASURED on a project that ran `/task` daily for a month, from its session transcripts: 0 of 22 card runs reached the
command `/task` routes to (`/add-feature`, `/fix-bug`, `/do`), 0 of 238 card-building agents did,
no architect or plan critic ever read a design, a second reader ran on 2 cards in 21, and every
card still closed. The session built the card itself, and the closing checks read only the
requirement list, which a hand build ticks as easily as a routed one. A sentence saying "dispatch
it" changed nothing. This file is what makes the chain checkable: the routed command leaves a
record of every stage it ran and every reviewer it dispatched, and the closure check
(`requirements-check.py`) refuses a card whose record is missing or short.

## 1. Who writes it, and where

Under `/task` (a dispatch carrying `card=` and `record=`), the command `/task` routed the card to —
`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize`, or any other build command —
writes three files into the record folder (`record=`, the main checkout's
`ops-local/refine/<card-key>/`, beside `brief.md`):

| File | Written | Holds |
|---|---|---|
| `run.json` | at the run's start, and a stage appended as each one ends | what ran, when, at what tier, by whom (§ 2) |
| `design.md` | before any code, above trivial (§ 3) | the technical design the plan critic read |
| `review.md` | as each reviewer returns | every finding of every reviewer and what became of it (§ 4) |

Each reviewer's own verdict is copied into the folder beside them (`review-<agent>.json` or `.md`),
so the record outlives the run folder and the worktree. Written as the run goes, never at the end:
a session that dies mid-build leaves the stages it finished. None of it is committed — the folder
travels on the `task-briefs` branch with the brief (`task.md` § *Board comments*). A direct run (no
`card=`) writes none of it; its own run folder is its record.

`/task` adds the last stage itself: the second reader (§ 7) after the routed command returns.

## 2. `run.json`

```json
{
  "kind": "card-run",
  "card": "ABC-123",
  "command": "add-feature",
  "tier": "T2",
  "tier_reason": "risk-tier.py: write-path — a new refund endpoint",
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

- **`tier`** is the routed command's own word: `T0`–`T3` (the delivery run, `tiers.json`), or
  `trivial` / `standard` / `heavy` (a closure-verb table). **Trivial** means `T0`, or a command's
  own trivial row (`/fix-bug`: one site, one line, the root cause plain from the report). Every
  other tier is above trivial. `tier_reason` says why, in one line; a trivial card that grows a
  second site is promoted and its record says so.
- **`touches`** lists the areas the diff reaches (§ 5), read from the diff, not from the plan.
- **`stage`** is one of: `design`, `design-review`, `build`, `tests`, `review`, `second-reader`.
  `at` is the ISO-8601 time the stage ended (`build`: when it started). What `design` is per
  command is § 3.
- **`verdict`** is the path of the reviewer's own output, relative to the folder. A reviewer
  whose pack is not installed is written `"verdict": "UNREVIEWED — <agent> not installed (<pack> pack)"`:
  the record is honest, and the card does not close (§ 8).

## 3. `design.md` — the technical design, before code

Above trivial, written before the first production line and read by the plan critic (§ 6):

| Command | `design.md` holds |
|---|---|
| `/add-feature` | the run's `design.md` (P4/P5), or `plan.md` at T1: components, interfaces, data changes, screens, who owns each write, why this shape |
| `/fix-bug` | the diagnosis and the fix: root cause, every site the similar-bugs scan found, the fix's shape, where the guard lives (server, not only the screen), the failing test |
| `/enhance-ui` | the scope tier, the variant chosen, the files and shared pieces it changes, the states each surface keeps |
| `/refactor`, `/optimize` | the moves in order, the behaviour each keeps and the test that pins it, what is measured before and after |

It names, for each business fact the change shows or writes, the one place that fact is stored
and every reader of it (found by search) — the question the second reader asks again at the end.

## 4. `review.md` — every finding and its outcome

One `## <agent>` section per reviewer that ran, the plan critic and the second reader included,
then one line per finding, its outcome last:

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

A table row works the same way (`| F1 | … | fixed 1a2b3c4 |`, the outcome in the last cell). A
section with no finding says `- none`. A finding reported and then dropped — the one that shipped
because nothing tracked it to a fate — is an open line here, and the card stays open.

## 5. The review rule — one rule, every command

Under `/task`, review is not ceremony a tier may skip. Every routed command dispatches, after the
build and before it returns:

- **at every tier:** `code-reviewer` (code-quality pack) and `test-reviewer` (testing pack);
- **above trivial, also the reviewer of every area the diff touches:**

| Area (`touches`) | The diff reaches | Reviewer (pack) |
|---|---|---|
| `api` | a route, handler, controller, request or response shape | `api-reviewer` (backend) |
| `ui` | a screen, page, component, form or style | `ui-reviewer` (frontend) |
| `i18n` | a locale file or a user-facing string | `i18n-auditor` (frontend) |
| `a11y` | an interactive element, a form, focus or colour | `accessibility-auditor` (frontend) |
| `tenant` | a read or write of tenant-scoped data, a cache key or a job, in a multi-tenant project | `tenant-isolation-reviewer` (security) |
| `schema` | an entity, migration, index or constraint | `schema-reviewer` (database) |
| `security` | anything on the standards gate's Step 1b security trigger list | `security-auditor`, through the one `/security-audit --working-tree` run (security) |

A command's own reviewer tables (a lane's § Review, `/review-changes`' categories, `/fix-bug`'s
signal cascade) add to this floor and never remove from it. A reviewer that is not installed is
`UNREVIEWED(<axis>)`, never a review the builder performs itself, and the card does not close
until the pack is installed (`/setup-project --include=<pack>`). Each reviewer's findings go into
`review.md` (§ 4), each with its outcome, before the command returns.

## 6. The design read — `plan-critic`, before code

Under `/task`, above trivial, `plan-critic` (delivery pack) reads `design.md` (and the plan and
acceptance contract where the command writes them) before the first production line: at every
tier, beside the person's own gate at T3, never instead of it. Its findings go into `review.md`
under `## plan-critic`; an IMPORTANT one is fixed in the design, decided or asked before the build
starts, and the `design-review` stage is timed before `build`. A command with no run folder hands
it the record folder's `design.md` and `brief.md` in place of `ai/runs/<run-id>/`.

Without the delivery pack there is no `plan-critic` to read the design: `/task` stops before
dispatching and says the install is stale (`task.md` Phase 4), as `/do` does for an `/add-feature`
that predates the delivery pack.

## 7. The second reader

After the routed command returns, `/task` dispatches one reader who did not build the card, with
the fixed prompt in [`second-reader-build.md`](second-reader-build.md), filled only with the
card's paths — never narrowed, never with the builder's account. It writes `second-reader.md` into
the record folder; `/task` copies its findings into `review.md` under `## second-reader`, gives
each an outcome, and adds the `second-reader` stage and agent to `run.json`.

## 8. What the closure check refuses

`python3 .claude/scripts/requirements-check.py <record folder>` (`~/.claude/scripts/` where the
project has no copy; `--record-only` beside a project's own closure check, which reads the list)
exits 1 when:

- the folder has no `run.json` — no routed command recorded building the card;
- `run.json` names no `command`, `tier` or `tier_reason`;
- a stage the tier requires is missing or has no time — `build`, `tests`, `review`,
  `second-reader` always; `design` and `design-review` above trivial — or the design was read
  after the build started;
- `design.md` (above trivial) or `review.md` is missing or empty;
- a reviewer § 5 or § 6 requires is not in `agents`, is `UNREVIEWED`, or its verdict file is not there;
- `review.md` lacks a reviewer's section, or a finding ends in anything but `fixed <sha>`,
  `decided — <reason>` or `asked — <where>`.

The check reads what the record says ran; it cannot prove a reviewer read well. That is the second
reader's job (§ 7), and the person's at the merge.
