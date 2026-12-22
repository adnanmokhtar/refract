---
purpose: When a run stops to ask the person, decided by one project setting instead of a line in each command — technical calls decided by the run, business gaps asked once at the start, no stop mid-run, and one list of the run's own decisions at the end for the person to approve or send back.
---

# Ask policy — when a run asks the person, and what it shows at the end

A command used to carry its own "ask the person" or "wait for approval" line before a technical
choice, a shared-utility change, a plan or a refactor. Each line was right alone; together they
kept a person at the keyboard for the whole run, answering questions the project's own rules
already settled. **This file decides when a run asks.** A command keeps what its line is about —
the decision card, the question, the gate, the brief — and its "stop and ask" goes through here.

Used by every command and agent that asks the person: `/task` and the commands it routes to
(`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor`, `/optimize`, `/do`), the reviewers a card
run needs, [`study-before-build.md`](study-before-build.md) § 6–7,
[`decide-before-change.md`](decide-before-change.md) § 8, and
[`interview-loop.md`](interview-loop.md).

## 1. The setting

`askPolicy` in the project's tracked `.claude/task-flow.json`, beside the board flow:

```json
"askPolicy": {
  "technical": "decide",
  "business":  "ask",
  "plan":      "approve",
  "midRun":    "park",
  "report":    "end",
  "tierGates": "human"
}
```

| Field | Values | Says |
|---|---|---|
| `technical` | `decide` · `ask` | a technical choice is made by the run (§ 3), or asked |
| `business` | `ask` · `decide-and-report` | a business gap is asked, or decided by the run and listed |
| `plan` | `approve` · `no` | the brief or plan waits for the person's OK at the start, or not |
| `midRun` | `park` · `ask` | a question met during the build parks its piece, or waits in the session |
| `report` | `end` · `none` | one list of the run's own decisions at the end, or none |
| `tierGates` | `human` · `brief` | `/add-feature` T3's H1 and H2 wait for a person, or the approved brief and plan-critic stand in for them (§ 8). H3 and H4 stay human under both |

**Read by a script, never by eye:** `python3 .claude/scripts/task-file.py policy` (the global
`~/.claude/scripts/` copy where the project has none) prints the policy in force as one JSON line,
with where it came from. A value outside the table is a config error (exit 2), never a guess.

- **No `askPolicy` → today's behaviour:** `technical: ask`, `business: ask`, `plan: approve`,
  `midRun: ask`, `report: none`, `tierGates: human`. The global commands are symlinks into this repo, so a change here
  reaches every installed project on its next turn; a project that never chose must not start
  deciding on its own because Refract was pulled. A field left out of `askPolicy` takes the same
  value.
- **A new project is given the recommended policy:** `technical: decide`, `business: ask`,
  `plan: approve`, `midRun: park`, `report: end`. `/setup-project` in CREATE mode writes it into the
  tracked file (`task-file.py policy --init --apply`, run by `apply-baseline-sync.sh --apply
  --mode=create`), where the team sees it in the diff and changes it. A refresh, an enhance or a
  refine never sets one: it keeps a project's own `askPolicy` byte for byte, and a project with none
  stays on today's behaviour while the run's final report names the command that sets it — a
  refresh that switched policy would leave the cards in flight failing a close they were never
  asked to prepare for. Why this one:
  technical calls follow written rules and are cheap to send back from a list, a business gap is
  not the run's to settle, and one OK at the start costs a team one reply. A team that answers the
  questions and trusts the plan sets `plan: no`.
- **`planApproval`** (the older key): `person` reads as `plan: approve`, `none` as `plan: no`;
  `askPolicy.plan` wins where both are set.
- **One run may ask more, never less.** The person's words for this run — "ask me" or "ask
  first" anywhere in the request, or the same in their language (for example «اسألني»), or `--ask` —
  set `technical: ask`, `business: ask`, `plan: approve`, `midRun: ask` and `tierGates: human` for that run only
  (`policy --words="<the request>"` reads it). Nothing in a request loosens the setting: a team that
  wants fewer stops changes the file, where it is reviewed.

## 2. Technical or business

**Technical** — how the thing is built: naming, layering, where a helper lives, which sibling to
mirror, a closure verb, a test's shape, an index, a cache, a library inside the project's stack, a
shared unit extracted, which option of a decision card. It is settled, in this order, by the
project's rules (`CLAUDE.md`, `.claude/rules/`, `ai/` conventions, ADRs), by its structure (the
sibling the change mirrors), then by best practice (`templates/governance/`).

**Business** — what the product does, for whom:
- a rule nothing written settles, where two readings give two outcomes;
- money: a price, a fee, a balance, a refund, who pays;
- who may do what: a role, a permission, another account's data;
- what a customer sees, waits for or is refused; new user-facing copy.

**Neither, so never asked:** a point the task's own definition, a recorded rule, a precedent in
the code or an earlier answer settles. It is decided, with its source written beside it
([`study-before-build.md`](study-before-build.md) § 6, stage one).

**When unsure which:** a question a product owner could answer without reading code is business.

## 3. What each mode does

- **`technical: decide`** — the run takes the option the rules above give and builds it. A
  decision card ([`decide-before-change.md`](decide-before-change.md)) is still written whole,
  evidence and options included; the run takes its `Recommend:` line, writes the pick to the
  card's store as ``Decision: <option> — decided by the run (askPolicy) · run `<run_id>` · `<key>` `` (its
  `decide-before-change.md` § 8 key, in backticks), and lists it (§ 5). The
  pick that would be one-way, or cost money every month, is § 6's and is asked.
- **`technical: ask`** — the card or question goes into the start batch (§ 4), as the command
  describes it.
- **`business: ask`** — the question goes into the start batch, in the form
  [`study-before-build.md`](study-before-build.md) § 6 gives it: what the system does today, an
  example with names and numbers, the options, and the recommended one.
- **`business: decide-and-report`** — the run takes the recommended option, records the question
  in the task file's `## Questions` answered by `the run`, and lists it as `business` (§ 5).
- **`plan: approve`** — the brief or plan waits for the person's OK, shown in the same batch as
  the questions, so one reply answers and approves.
- **`plan: no`** — once the start batch is answered (or had no question), the build starts. The
  brief and the plan are still written and shown; nothing waits on them.
- **`midRun: park`** — a question met only during the build never waits at a prompt. The run parks
  the piece its answer changes, with the work that depends on it, builds everything else, and
  lists the question in the end report. In the task file the question is a `## Questions` row
  answered `parked — <what waits>` by `the run`, and each step it holds is ticked
  `--skipped "parked on Q<n> — <what waits>"`; later steps are built and ticked as usual. Under
  `/task` the card is then parked as `/task` § *Parking* describes; the answer resumes it.
- **`midRun: ask`** — the run asks in the session when the person is there, as each command
  describes; with nobody there (a drain, a dispatched or background run) it parks as above.
- **`report: end`** — § 5, held by the gate in § 7.
- **`report: none`** — no list; the decisions stay where each command records them.

## 4. When a question may be asked — once, at the start

Every question the policy asks — business, technical under `technical: ask`, the plan's OK under
`plan: approve` — comes in **one batch** at the end of the study, before the first line of code:
`/task refine` and the brief ([`study-before-build.md`](study-before-build.md) § 6–7), or a direct
run's brief. The person answers once; the run then goes unattended to the end.

After that start, nothing stops the run but § 6. A sweep that shows decision cards in two rounds
(`decide-before-change.md` § 8) shows the second round's cards in the end report: built under
`technical: decide`, parked with their work under `technical: ask`.

## 5. The end report — the run's own decisions, for approval

When the run ends, done or parked, it shows the person ONE report: every decision it made on its
own, each to approve or send back, then every parked question, then every note that waits before
production (the task file's `## Before production`, [`task-file.md`](task-file.md)). It is written in two places:

- the task file's `## Decisions` section ([`task-file.md`](task-file.md)), committed with the code
  (a direct run with no task file: `decisions.md` in its run folder, `ai/runs/<run-id>/`);
- `decisions.md` in the record folder (`record=`), written by
  `task-file.py report <file> --record=<folder>`, which also prints the report for the chat.

```markdown
## Decisions
| # | Decision | Kind | Why | Where | Verdict |
|---|---|---|---|---|---|
| D1 | Q4: a split order refunds each part on its own | business | the partial-refund rule (`docs/rules.md` § 3) | `src/refunds/split.ts:40` | awaiting |
| D2 | code-reviewer F1.2: the helper keeps the sibling's rounding | finding | one rounding rule in both sheets | `src/sheets/total.ts:22` | awaiting |
| D3 | an index on order_items(order_id) | technical | the measured plan (`ai/optimize/decisions.md`) | `db/migrations/0042_items_order.sql` | awaiting |
```

- **What goes in:** every pick a stop line would have asked for (a decision card's option, one of
  two reasonable shapes, a primitive built); every business point the run settled itself; every
  `## Questions` row answered by `the run`, named by its `Q<n>`; every reviewer finding closed
  `decided — <reason>`, named `<agent> F<n>` (`card-run-record.md`). Not: a line the spec states
  word for word, or a step with one way to do it.
- **Kind:** `technical`, `business` or `finding`.
- **Why:** the rule, the sibling, the precedent or the practice that settled it, cited.
- **Where:** the `path:line` it landed in, or `none — <why>` for a decision to leave something.
- **Verdict:** `awaiting` until the person reads it; then `approved <role> <date>`, or
  `sent back — <what to change>`, which reopens the card as a new step (`State: returned`) and
  blocks the close until the verdict also reads `· resolved <sha>`: a commit of this branch made
  after the commit that wrote the send-back, changing more than the task file. That check only
  proves something changed after it; what clears a send-back is the person re-reading the row and
  changing its verdict to `approved`.
- **`None: <why>`** when the run decided nothing on its own — never beside rows, never without why.
- **Every line saying `decided by the run`** carries its key in backticks, and a row names that key
  in backticks: the record folder's files, this run's own `ai/runs/<run_id>/`, and what this
  branch's own commits added to the decision stores since the plan's commit (`decide-before-change.md`
  § 9). Another run's folder, and store lines a merge brought in, are not this task's; in a store
  git does not track, only lines naming this run or card count, and a store without them is
  skipped, said in one line. A record with no run id (run.json `run_id`, brief.md `run:`) is refused.

Under it, the parked questions, each in § 3's question form, with what waits on it. The chat gets
the same, short: the decisions numbered, one line each, then "approve all, or send back by
number", then the parked questions, then each waiting note with its example, count and proposal.

## 6. What always asks, whatever the policy says

These are asked, or under `midRun: park` parked with their piece; never done unasked, never
decided by the run, and never listed as done:

- deleting or overwriting data or history: rows, a table, a file a person wrote, a branch, a
  force push, a hard reset;
- production: a deploy, a write to production data, a change to a live system or account, and
  connecting to, or running any statement on, a target that may be production (a host that may
  alias it, an `EXPLAIN ANALYZE`, a live probe);
- money moved: a charge, a refund or a payout run against real accounts, a paid service, capacity
  raised at a monthly cost;
- a migration that rewrites, locks or cannot undo live data — applying it to a live database, not
  writing and testing it;
- a one-way door: a public contract changed, the first stored event, any option
  [`decide-before-change.md`](decide-before-change.md) § 4 marks one-way;
- a gate a command reserves to a human by tier (`/add-feature` H1 and H2 at T3 — unless
  `tierGates: brief`, § 8 — H3 and H4), and anything the project's own rules reserve to a person.

A command's own "asks the user when" or "STOPS before" list is read through this policy, except
its items this section names: those are asked under any policy, wherever the list sits. The hooks
(`guard-destructive.sh`, `guard-irreversible.sh`) still ask on their own; this list is what the run
asks before it reaches them.

## 7. The gate

Under `report: end`, `task-file.py check <file> --stage=close --record=<folder>` refuses to close a
task while:
- the task file has no `## Decisions` section (a list, or `None: <why>`), or says `None` beside
  rows or without a reason;
- a `## Questions` row answered by `the run` (or `the run (…)`) is not in it;
- a `decided by the run` line in the record folder, this run's `ai/runs/<run_id>/`, or added to a
  decision store by this branch's own commits since the plan's, names no key in backticks, or no
  row names its key in backticks;
- a `sent back —` verdict has no `· resolved <sha>` in this branch made after the commit that wrote
  it and changing more than the task file;
- the record folder names no run id;
- a reviewer finding closed `decided —` in `<folder>/review.md` is not in it;
- a row has no reason, names a place that is not in the tree, or carries a verdict outside § 5;
- `<folder>/decisions.md` is missing or does not list every row (`task-file.py report` writes it).

Under any policy it refuses a step parked on a question the file does not hold, a parked question
no step names, and a close while a question is still parked: the card is parked, not done.
`tests/task-file/run.sh` pins each of these.

A direct run (no `/task`, no task file) is held at its close by `gate-check.py` G1 `decisions`: for
every run of the change whose `run.json` says `closed`, `task-file.py decisions ai/runs/<run_id>`
applies the same row rules to `ai/runs/<run_id>/decisions.md`, and refuses it missing. A change that
carries a task file is the task's and is held by the check above instead. The gate ships in `shadow`, as every
new gate does (`.claude/gates.json`): recorded in `.claude/evidence/`, and raised to `warn`, then
`block`, once its false-block rate on real runs is measured.

## 8. Tier gates — `tierGates`

Money and migration cards score T3 (`risk-tier.py`), and T3 reserves H1 (the requirements) and H2
(the design and plan) to a person. A project whose rules already say technical calls and migrations
are written and tested without asking, and approved at release, stopped twice in every such run
under `plan: no`. `tierGates` says which:

- **`human`** (the default, and what a project with no setting gets): H1 and H2 at T3 wait for the
  person, as `/add-feature` describes — asked in the session, or the card parked at the gate.
- **`brief`**: at T3 the brief the person approved (under `plan: approve`) or the brief `/task`
  built with no open question (under `plan: no`), together with `@plan-critic`'s PASS on the
  design, plan and acceptance contract (no IMPORTANT finding standing), stand in for H1 and H2. The
  run records `{gate: H1, by: brief}` and `{gate: H2, by: plan-critic}` in its `run.json`
  `approvals[]`, and lists them as ONE row of `## Decisions`, kind `gate`, naming H1, H2 and the
  tier, with the tier's reason in Why: `| D3 | H1, H2 at T3 taken by the approved brief and
  plan-critic PASS | gate | T3 — risk-tier.py: money movement (refund) | ai/runs/<id>/design.md | awaiting |`.
  `task-file.py check --stage=close` refuses a T3 card's close without that row (any `report`).
- **Never under either value:** H3 — anything irreversible: production, a destructive change,
  money moved against real accounts, a migration applied to live data (§ 6) — and H4, the merge,
  stay with the person. A plan-critic IMPORTANT finding still stops the build as it does at T1–T2.
- A run's "ask me" (§ 1) sets `tierGates: human` for that run.
