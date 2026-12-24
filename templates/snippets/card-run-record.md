---
purpose: The record a card on /task's full path keeps in its record folder (run.json, design.md, review.md), the one review rule, the design read, the second reader, and what the closure check refuses.
---

# The card's run record: what ran, proved by files

For a card on `--path=full`, or one opened before 2026-12-24. Any other card has one file and one review (`/task` § 1, § 5),
and a direct run (no `card=`) writes none of this. A record the builder writes about itself proves nothing, so this one
rests on git and on each reviewer's output as Claude Code recorded it.

## 1. Who writes what, and where

The routed command (`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize`, or `/task`'s own session) opens
`ai/runs/<run_id>/` in the card's worktree (`<YYYYMMDD>-<slug>-<4hex>`), briefs every reviewer with that `run_id`, and writes
in the record folder (`record=`, `ops-local/refine/<card-key>/` of the main checkout) as it goes, never at the end:

| File | Written by | Holds |
|---|---|---|
| `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (worktree) | `persist-review.sh` alone, when a dispatched reviewer returns its `refract/findings/v1` object | the findings, the round, and the stamp: who signed, what it judged. No tool may write there |
| `run.json` | the routed command, one stage as each ends | § 2 |
| `design.md` | the routed command, before any code, above trivial | § 3 |
| `review.md` | the routed command, as each reviewer returns | § 4 |

`/task` itself writes only two things:
- **Before a dispatch that starts a build:** move the last build's `run.json`, `design.md`, `review.md` and
  `second-reader.md` into `runs/<n>/`, and append `dispatched: <time> <head sha>` to `brief.md`. The command copies it into
  `run.json` as `"dispatch"`. A resume (`--resume=<run-id>`, or `resume=1`) moves nothing and only appends. A resume in a
  **new session** dispatches plan-critic and every reviewer of the current build again in that session.
- **After the command returns:** the second reader's part (§ 7). What the command did not record did not happen.

## 2. `run.json`

```json
{
  "kind": "card-run", "card": "ABC-123", "command": "add-feature",
  "tier": "T2", "tier_reason": "risk-tier.py: write-path, a new refund endpoint",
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
  "agents": [{"agent": "plan-critic", "stage": "design-review"}, {"agent": "code-reviewer", "stage": "review"}]
}
```

- **`tier`** is one of the command's own words. Trivial skips the design read and nothing else, and one that grows a second
  site is promoted:

  | Command | Tiers | Trivial |
  |---|---|---|
  | `/add-feature` | `T0` `T1` `T2` `T3` | `T0`: documentation or configuration that does not run |
  | `/fix-bug` | `trivial` `standard` `heavy` | `trivial`: one non-test file |
  | `/enhance-ui` | `leaf-local` `token` `wrapper-variant` `wrapper-extract` | `leaf-local`, never on a schema, security, tenant or money path |
  | `/refactor` | `trivial` `standard` | `trivial`: one non-test file |
  | `/optimize` | `standard` `heavy` | none |
  | `task` | `small` `medium` `large` | `small`: no design read, no second reader; never on a schema, security, tenant or money path |

- **`stage`**: in that order, `at` the time it ended (`build`: started), `head` the worktree's `HEAD` then. No product
  code is committed before the `design-review` head, and nothing but the task file after the last `review` head.
- **`red`**: `/fix-bug` at every tier, `/add-feature` above `T0` and every `task` path run the new test red before the code,
  through `.claude/hooks/test-lane.sh record '<cmd>'`; `cmd` names a test file of the card. A change that runs nothing
  writes `"red": "n-a — <reason>"`. On a `task` path the same `cmd` is run green once more after the last commit.
- **`verdict.json`**: at those tiers of `/fix-bug` and `/add-feature`, `@verifier` runs last, on the final code, and
  `persist-verdict.sh` writes it. A `FAIL`, none, or a file changed after it stops the card before the PR.
- **`agents`**: every reviewer that ran, by its exact name. One not installed is
  `"verdict": "UNREVIEWED — <agent> not installed (<pack> pack)"`, and the card does not close.

## 3. `design.md`: the technical design, before code

`/add-feature`: components, interfaces, data changes, screens, who owns each write, why this shape. `/fix-bug`: the root
cause, every site the search found, where the guard lives, the failing test. `/enhance-ui`: the tier, the variant, the shared
pieces and states. `/refactor`, `/optimize`: the moves in order, the test that pins each, what is measured. In all of
them: for each business fact the change shows or writes, the one place it is stored and every reader of it, by search.

## 4. `review.md`: every finding and its outcome

One `## <agent>` section per reviewer, `plan-critic` and `second-reader` included. A finding is **`F<round>.<n>`** (round 2's
`F-1` is `F2.1`), one line, outcome last. Every stamped finding is there; earlier lines stay; no other list item, no code
fence.

```markdown
## code-reviewer
- F1.1 · IMPORTANT · the refund guard lives only in the screen · fixed 1a2b3c4
- F1.2 · NIT · the helper repeats the sibling's rounding · decided — kept: the sibling rounds the same way
- F2.1 · IMPORTANT · is a partial refund allowed after dispatch? · asked — question 4 on the card

## test-reviewer
- none
```

Only three outcomes close one: `fixed <sha>` (a commit of the card that changes product code), `decided — <reason>` (a rule, a
precedent, or a false positive with its proof), `asked — <where>` (`study-before-build.md` § 6).

## 5. The review rule: one rule, every command

After the build and before the command returns, at every tier: `code-reviewer`, `test-reviewer` above a small card, and the
reviewer of every area the diff touches.

| Area (`touches`) | The diff reaches | Reviewer (pack) |
|---|---|---|
| `api` | a route, handler, request or response shape | `api-reviewer` (backend) |
| `ui` | a screen, component, layout, style sheet | `ui-reviewer` (frontend) |
| `i18n` | a locale file, a user-facing string | `i18n-auditor` (frontend) |
| `a11y` | an interactive element, a form, focus, colour | `ux-reviewer` (ui-ux), else `accessibility-auditor` (frontend) |
| `tenant` | a read or write of tenant-scoped data, a cache key, a job | `tenant-isolation-reviewer` (security) |
| `schema` | an entity, migration, index, constraint | `schema-reviewer` (database) |
| `security` | authentication, permissions, sessions, tokens, secrets | `security-auditor`, through one `/security-audit --working-tree` run (security) |
| `money` | a wallet, payment, refund, invoice, balance, ledger, price | `domain-model-auditor` (business) |

- **A small card** (up to `THR-REVIEW-SIZE.small_card_lines` lines of product code): `code-reviewer` reads it alone, its brief
  naming every area, beside the second reader and the reviewer of each risky area (`tenant`, `schema`, `security`, `money`).
- **Dispatch by `subagent_type`**, with the `run_id`. A reviewer not installed is never replaced by the builder.
- **One round, then one reader.** Everyone reads once, in one message, beside the walk on the running app. Fix every
  finding together. Then one `code-reviewer` reads the fixes; a risky area's reviewer runs again only when a fix is in its
  area.
- **Until a reading is clean:** an IMPORTANT finding of that reader is fixed and read again by the same one. After a clean
  reading, a last change of at most `THR-REVIEW-SIZE.small_fix_lines` lines outside a risky area needs no reader.
- **The third IMPORTANT finding in one place** means the design is wrong: write every case in one table, replace the
  piece, test it against the table.
- **Always fixed:** a wrong result a user can reach, or a requirement not met. Anything else found after round one is
  `decided`. A defect already on `<base>` is listed for a card of its own, unless this change makes it worse.
- **Reviewers start no suite.** They get the results, the list of what the builder broke on purpose, and the running app's
  address and pictures in the brief. Tests run twice: when the code is done, and after the batch of fixes.
- **Write into the project before the last review:** knowledge files, the changelog and changed rules are reviewed with
  the code.

`requirements-check.py` derives the areas from the paths of `<base>...HEAD` and refuses one that `touches` leaves out. A
project sets its own in `.claude/task-flow.json`; each `areaPaths.<area>` replaces that area's default, `[]` turns it off:

```json
"areaPaths": { "tenant": ["src/orders/**"], "money": ["src/wallet/**"] }, "multiTenant": true,
"reviewSize": {"smallCardLines": 150, "smallFixLines": 40, "largeCardLines": 800}
```

`"multiTenant": true` must list `areaPaths.tenant`. An area no path reaches has its reviewer run again after any later fix.

## 6. The design read: `plan-critic`, before code

Above trivial, `plan-critic` (delivery pack) reads `design.md`, the plan and the acceptance contract before the first
production line, beside the person's own gate at T3 and never instead of it. An IMPORTANT finding is fixed, decided or
asked before the build starts. Without the pack `/task` stops before dispatching.

## 7. The second reader

In the first round, one reader who did not build the card gets the prompt of
[`second-reader-build.md`](second-reader-build.md), filled only with the card's paths and `run_id`. It writes
`second-reader.md` (one line per check A1-A3 and B1-B7, each finding `- F<n> · …`, last `checked: A1-A3, B1-B7 · findings: <n>`)
and returns its findings object, lens `second-reader`. The routed command fixes its findings with the round's others, never
`/task`: when `/task` dispatched the reader itself, it resumes the command with them.

## 8. What the closure check refuses

`git fetch`, then from the main checkout, never the card's worktree:

`python3 .claude/scripts/requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>`

`<base>` is the merge-base of `HEAD` and the remote's `branchFrom`. Add `--record-only` beside a project's own closure
check. Exit 0 holds, 1 names what is missing, 2 is a usage error; `--version` prints `requirements-check record <n>`. It
refuses a missing or out-of-order stage, code before the design read or after the last review, an area without its reviewer,
a finding without an outcome, no red run, no `PASS` verdict, and any stamp that is stale or that Claude Code's own
`subagents/agent-<agent_id>.jsonl` of this session does not show. A reviewer that returned no findings object is dispatched
again. Read the message; fix the cause, never the record.

It stops a session that skips the team, not one that fabricates evidence, and it cannot prove a reviewer read well: that is
the second reader's job, and the person's at the merge.
