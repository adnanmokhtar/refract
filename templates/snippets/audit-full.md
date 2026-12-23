---
purpose: What /audit needs only sometimes, which is the review matrix and its ledger, the plan and assessment files, the fixing order, a run over several days, the per-stack targets and the 13 scale questions by stack. The command's page names the one section to open.
---

# /audit: the rare cases

Read the section the page named, and no other.

## Phase 0: the review matrix

Needed for `--surface`, `--concern`, a plan or an assessment. A **cell** is one concern (or axis) on one surface: `C8 Authorization × background-jobs`.
`scripts/resolve-review-matrix.sh <repo>` works the cells out and prints the ledger; by hand:

```
SURFACES  ←  `technical_signals` in `.claude/_extracted-codebase.md` § 11, kept when _review-model.md § 2.1 knows the name
           +  `_database` `_deployment` `_routes` `_screens`, each only when the project has one
AXES      ←  _review-model.md § 4, with the gates in § 5
CONCERNS  ←  _review-matrix.md § 2, the checklist of each surface
```

- Both spellings of `technical_signals` count: on its own line, or a bold label with the list on the next line. Compare the list with the evidence table above it: a signal evidenced but not listed, or listed with no evidence, goes in the report.
- A partial signal is a denominator: `multi-tenant: partial 117/242` asks about the other 125 files by name.
- `--surface=<list>` takes keys of `templates/domains/_registry.md` or a structural surface; `--concern=<list>` takes `C8,C9` or `authorization,idempotency`. An unknown name stops the run.
- Kind gates use only `browser | server | mobile | cli | any`.
- No § 11: surfaces come from the structure alone. Say so, and mark each signal cell `unresolved: § 11 missing`.
- **A domain's lens.** A surface whose domain is installed is read with `.claude/lenses/<d>-review.md`, by the `reviewer` (else `fallback`) that `~/.claude/templates/domains/<d>/_version.json` names. Lens file missing: `unreviewed: lens missing`, never graded from memory.

## Phase 2b: the cell ledger

The first section of `ai/audit/plan.md` and `ai/audit/assessment.md`, before any finding. It says what was looked at, so that "no findings" means something. Every cell is in one of three groups:

- **Reviewed**: someone read the material with that question.
- **N/A**: it cannot apply here. Always with a reason; never a bare `N/A`.
- **Live, unreviewed**: it applies and nobody looked. Give the size of the surface. Never fold it into N/A.

```
## Cell ledger: 11 surfaces × 12 concerns = 132 cells

Reviewed          78
N/A               31
Live, unreviewed  23

| Cell | Surface population | Why nothing ran |
|---|---|---|
| Authorization × background-jobs | 34 job classes | no page or lens asks it |

variants scored 19 / 19 resolved
```

The three counts add up to the total; `validate-audit-artifacts.sh` checks it. A cell missing from all three is a fault in the scoping: say so. Each surface and variant was graded on the page's "every module" question; the grades sit in `ai/audit/scores/<surface>/<variant>.md` (`index.md` for the default). Fewer graded than found: finish them, or count the rest as live, unreviewed.

## Plan

`--plan-only` writes `ai/audit/plan.md` and stops. No source edit, no commit, except one `chore(decision)` commit of `ai/audit/decisions.md` when the person picked.

- After the ledger, one row per finding, ranked P0 to P4: id, cell, `path:line`, what goes wrong, impact at the target (measured, or rate × cost worked out), blast radius, cost, closure verb, and the row that must land first.
- `validate-audit-artifacts.sh` (`--strict`, `--quiet`) checks: every P0 names its mechanism and trigger number; P0 to P2 cite a line; no hand-waves.
- A target the infrastructure cannot reach (a million requests a second on one database) stops here with the arithmetic: lower the target, or `/provision-tier`.

**Decisions.** A row whose fix is a choice (a cache, breaker, queue, store or dependency; an index or migration on a filled table without a measured `WORTH IT`; a capacity value; a P3 structure; options that differ in cost, risk or undo) becomes a card in `ai/audit/decisions.md` by [`decide-before-change.md`](decide-before-change.md). Read that file first: a row already picked is not asked again (match by its key, `<change>:<target>`). Show all cards together and wait once, as `askPolicy` says. Leaving it is an option, except for a security, data-loss or wrong-result fault. A row left stays in the plan as `left as is: <date>`. Unpicked: the row reads `Decide first:`.
Under `--drain` or `brief=approved` nobody is there to pick: do the rows that need no card, hold the carded ones and all that depends on them as `awaiting decision <key>`, and end with `NEEDS_INPUT` and the cards.

**`--plan`** does all this and also writes the handoff file `.claude/plans/audit-<slug>-<YYYYMMDD-HHmm>.md`, whose headers are in [`plan-flag.md`](plan-flag.md); `/execute-plan` refuses `ai/audit/plan.md` itself. Tiers in order become its steps, the cited files its outputs, the tier rules its constraints, the project's checks and each P0 and P1 test its verification. An unpicked row goes under `## Known unknowns`, never a step. Then exit.

## Assessment

`--assess` writes `ai/audit/assessment.md`: the state of the code for a senior reader. No plan rows, cards, commits or fixes; not with `--plan-only`. Every claim that something is wrong is a finding of the page's step 6. Headings name the project's own terms, and each line has its axis tag and `path:line`.

1. The cell ledger, in prose or as the table.
2. Eight sections, in this order. A section with nothing says so.
   1. **What is already good**: named parts with their line, no general praise. Fewer than three: say it is thin.
   2. **What needs improvement**: real gaps short of a redesign.
   3. **What should be unified**: the same thing done several ways; name the best one. → `/unify-surfaces` for screens, `/polish` for API shape.
   4. **What should be extracted or shared**: every copy listed, and where it should live.
   5. **What should be simplified**: layers and wrappers with no use.
   6. **What should be redesigned**: a load-bearing part that is wrong in itself. → `/optimize`, or an ADR.
   7. **What should be removed**: each with the search that shows no use.
   8. **What should be optimized**: the cost and the gain.
3. **Business rules and flows** `[business]`, **tests** `[tests]`, **screens** `[ui]`: from the newest report of `audit-business`, `test-audit`, `ui-audit`, else the page's questions, read-only. Screens come only from a report. No pack: `not reviewed: <pack> pack not installed (/setup-project --include=<pack>)`.
4. A verdict of three to five sentences: fit for production, for growth, for a new team; the two or three steps worth most.
5. `## Actionable next steps`, with ready commands.

## Fixing

Needs the plan above, the cards picked, a clean tree (`--allow-dirty` overrides) and passing type check and tests; red before you start: stop and say what is red. Read [`core-discipline.md`](../governance/core-discipline.md) first. If the scope overlaps a running V1 to V2 migration, V1 findings do not block V2.

| Tier | How | With each fix | Closure verbs |
|---|---|---|---|
| P0 | one at a time | a load or fault test (skill `chaos-test` where installed) in the same commit | `add-circuit-breaker` `add-timeout` `bound-buffer` `add-idempotency-key` `add-rate-limit` `partition-tenant-pool` `extract-from-request-path` `add-dlq` `add-replay-path` `make-stateless` `add-pool-sizing` |
| P1 | one at a time | a test that failed before, in the same commit; security ones are listed in `ai/security/regression-suite.md` | `add-input-validation` `parameterize-query` `escape-output` `add-authz-check` `rotate-secret` `pin-dep-version` `add-tenant-scope` |
| P2 | up to `--max-parallel` (5), by [`agent-fanout.md`](agent-fanout.md) | measured before and after, kept in `ai/audit/perf-wins.md`; a gain under 5% is dropped | `parallelize` `batch` `cache-with-explicit-ttl` `add-index` `project-columns` `push-down-filter` `add-read-replica-routing` `move-to-background-job` `add-pagination` `precompute` |
| P3 | one at a time | type check and scoped tests; an improvement row closes when its new grade passes | `move-responsibility` `introduce-abstraction` (3 sites or more) `fix-layering` `centralize-cross-cutting` `split-god-module` `decouple-cycle` |
| P4 | up to `--max-parallel`; `--skip-p4` leaves it out | behaviour unchanged | those of `/refactor`, and `remove` `inline` `dedupe` |

- **One commit per finding.** Lint, type check and scoped tests after each; coverage does not fall.
- A fix that must keep behaviour first gets a test on any branch it touches that has none (skill `test-shield`), else it is `blocked`.
- After each tier look again at the changed files: many later rows are gone. A row closes when the same check no longer finds it; `ai/audit/ledger.md` records `id:`, `status:`, `gaps_in:`, `gaps_closed:`, and `ai/audit/findings/<id>.md` the proof.
- **Stop and ask**: a fix would change behaviour nobody asked to change; it needs several pull requests; it changes infrastructure beyond a value. Rotating a live secret and running a migration are the person's.
- A first run does P0 and P1, then pauses.
- Last, unless `--no-boot-check`: skill `smoke-verify` starts the app. It does not start: the run failed.
- `ai/audit/final-report.md` lists the fixes by tier, commits, tests, measured gains, capacity before and after, then `Not validated:`, `Risks:`, `Revert: git revert <first>..<last>`, and `## Actionable next steps` with a bash block: one command for each thing left.

## A run over several days

`ai/audit/progress.md` holds targets, counts per tier (done, pending, halted), `## Awaiting decision` and `## Halted findings` with the reason. A plain `/audit` goes on at the next pending tier. With helpers, the merged rows are also kept by axis in `ai/audit/_arch.md`, `_quality.md`, `_security.md`, `_db.md`, `_perf.md`, `_scale.md`, `_infra.md`, `_observability.md`, and `_business.md`, `_readiness.md`, `_docs.md` when asked, so one axis can be opened again.

| Flag | Does |
|---|---|
| `--status` | prints progress, changes nothing |
| `--resume` | takes halted rows first, then rows whose pick has arrived |
| `--reset <id>` | checks one row again from the start |
| `--refresh` | reads again and adds new rows; keeps the old ones |
| `--re-audit` | ignores stored verdicts; a row that is back is `halted` and fixed again |
| `--restart` | empties the progress file; commits stay |
| `--ignore-ledger` | a wholly new read of every axis |
| `--surface-blockers` | prints every halted row, not only the summary |

Rows marked `left as is` or `awaiting decision` keep their mark under all of these.

## Targets

| Flag | For | When not given |
|---|---|---|
| `--target-rps=<N>` `--target-p95=<ms>` | server, serverless, pipeline | twice the measured rate, else 100; the SLO, else 200 |
| `--target-vitals=<spec>` | web: `fcp:1500,lcp:2500,tti:3000,inp:200,cls:0.1`, any part | the project's budget, else `fcp:1500,lcp:2500,tti:3000,inp:200` |
| `--target-cold-start=<ms>` | serverless, mobile | 1000 serverless, 1500 mobile |
| `--target-startup=<ms>` | CLI, library | 100 |
| `--target-bundle=<bytes>` | web, mobile (`300KB`, `2MB`) | the project's budget, else `THR-WEB-BUNDLE` for a route, 50MB for an app; with no declared budget a breach is `report-flagged`, never over budget |

A flag for another stack: use the one that fits and say so once. In a repo of several stacks each part takes its own flags and questions, and a fix that needs both sides (an idempotency key in the API and its sender) is one row.

## The 13 scale questions by stack

What to look for. A question with no meaning in a stack is N/A with that reason. #8 is for multi-tenant projects only.

| # | Server | Web app | Mobile | CLI, library | Serverless | Pipeline, job |
|---|---|---|---|---|---|---|
| 1 Hot path | endpoint × rate × cost | route × visits × LCP cost | screen × opens × jank | command × calls × time | handler × calls × billed ms | step × rows × time |
| 2 Fan-out | downstream HTTP, DB, RPC per request | fetch waterfall per route | request waves per screen | subprocesses per call | downstream calls per invoke | source and sink calls per task |
| 3 Sync I/O | outside HTTP with no timeout | sync XHR, big `localStorage` parse, long task | network or disk on the UI thread | HTTP or DNS on the fast path | outside call with no timeout | a call per row, not batched |
| 4 One bottleneck | a module or pool all requests share | a store every render reads | a singleton every screen needs | a global lock or registry | one dependency that caps concurrency | one resource that serializes the run |
| 5 Locks | long transaction, table or advisory lock over I/O, optimistic retry storm | task over 50 ms, layout thrash | blocked UI thread, ANR | file lock, mutex | conditional-write or shard contention | cluster lock |
| 6 Back-pressure | unbounded buffer, no rate limit, dead letter or replay | flood of state updates or messages | unbounded event or background queue | unbounded stdin or forks | unbounded fan-in, no dead letter | backlog, no checkpoint or retry limit |
| 7 Write amplification | many inserts per action | many renders or storage writes per action | many redraws per tap | many logs or files per call | many writes or publishes per invoke | output rows per input row |
| 8 Tenant blast radius | shared pool, no limit per tenant | one tenant's theme in everyone's bundle | N/A | N/A | one tenant takes all concurrency | one tenant skews the cluster |
| 9 Headroom | rate now against target, pool × replicas | bundle, vitals, heap | app size, memory, launch time | memory, start time | concurrency × ms, package size | throughput, lag |
| 10 SLO against actual | p50, p95, p99 | web vitals | jank, ANR, frame p95 | wall time | p99, share of cold starts | lag, success rate |
| 11 Idempotency | a write with no key | double click, optimistic update drift | tap spam, retry on reconnect | a second run after a partial one | at-least-once delivery | replayed source, no dedup key |
| 12 Statelessness | in-process cache, limiter, session, lock | state that belongs in the URL, store or server | state lost on process death | working directory, env, temp files in parallel runs | warm instance, `/tmp` left over | totals in a worker, no checkpoint |
| 13 Cold start | boot × restarts × replicas | parse, hydration, fonts | launch, no prewarm | eager imports | package and init × cold rate | scheduler and executor warm-up |

**Rendering waste** (web, mobile): state held too high, work in the render body, unstable subtrees or list items, unvirtualized lists, an animation that redraws the tree, a store that wakes everyone. Proof is a render count or frame time before and after.
