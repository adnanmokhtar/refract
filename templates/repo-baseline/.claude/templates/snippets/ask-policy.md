---
purpose: When a run stops to ask the person, decided by one project setting instead of a line in each command. Technical calls decided by the run, business gaps asked once at the start, no stop mid-run, one list of the run's own decisions at the end.
---

# Ask policy: when a run asks the person, and what it shows at the end

A command keeps what its line is about (the card, the question, the gate, the brief). *Whether it stops there* is decided
here, except for § 6, which is asked under any policy.

## 1. The setting

`askPolicy` in the project's tracked `.claude/task-flow.json`. Read it with `python3 .claude/scripts/task-file.py policy`
(`~/.claude/scripts/` where the project has none), never by eye; a value outside the table is an error (exit 2).

| Field | Values | Says |
|---|---|---|
| `technical` | `decide` · `ask` | a technical choice is made by the run, or asked |
| `business` | `ask` · `decide-and-report` | a business gap is asked, or decided by the run and listed |
| `plan` | `approve` · `no` | the brief or plan waits for the person's OK at the start, or not |
| `midRun` | `park` · `ask` | a question met during the build parks its piece, or waits in the session |
| `report` | `end` · `none` | one list of the run's own decisions at the end, or none |
| `tierGates` | `human` · `brief` | `/add-feature` T3's H1 and H2 wait for a person, or § 8 |
| `design` | `ask` · `judges` | a person picks between looks, or blind judges do and one finished design is handed over (UI pack, `references/choose-a-design.md`) |

- **No `askPolicy`, or a field left out:** `technical: ask`, `business: ask`, `plan: approve`, `midRun: ask`, `report: none`,
  `tierGates: human`, `design: ask`. A project that never chose does not start deciding on its own.
- **A new project** is given `technical: decide`, `business: ask`, `plan: approve`, `midRun: park`, `report: end`
  (`task-file.py policy --init --apply`, CREATE mode only). A refresh never sets or changes one: it names the command.
- **`planApproval`** (the older key): `person` is `plan: approve`, `none` is `plan: no`; `askPolicy.plan` wins.
- **One run may ask more, never less.** "Ask me", «اسألني» or `--ask` in the request sets `ask`, `approve` and `human` for
  that run (`policy --words="<the request>"`). Nothing in a request loosens the setting.

## 2. Technical or business

**Technical** is how it is built: naming, layering, which sibling to mirror, a test's shape, an index, a library inside the
stack, which option of a card. Settled in order by the project's rules, its structure, then best practice.

**Business** is what the product does, for whom: a rule nothing written settles, where two readings give two outcomes;
money and who pays; who may do what; what a customer sees, waits for or is refused; new user-facing copy.

**Neither, so never asked:** what the task's definition, a recorded rule, a precedent or an earlier answer settles. Decide
it and write its source beside it. Unsure which: a question a product owner could answer without reading code is business.

## 3. What each mode does

- **`technical: decide`**: build the option the rules give. A decision card is still written whole; take its `Recommend:`,
  write ``Decision: <option> — decided by the run (askPolicy) · run `<run_id>` · `<key>` `` to its store
  ([`decide-before-change.md`](decide-before-change.md) § 8, § 9), and list it (§ 5).
- **`technical: ask`**, **`business: ask`**: the question goes into the start batch (§ 4), in the form of
  [`study-before-build.md`](study-before-build.md) § 6.
- **`business: decide-and-report`**: take the recommended option, write the `## Questions` row answered by `the run`, and
  list it as `business`.
- **`plan: approve`**: the brief waits for the OK, shown with the questions so one reply does both. **`plan: no`**: once the
  questions are answered the build starts; the brief is still written and shown.
- **`midRun: park`**: never wait at a prompt. Park the piece the answer changes with what depends on it, build the rest,
  and list the question at the end. In the task file: a `## Questions` row answered `parked — <what waits>` by `the run`,
  and each step it holds ticked `--skipped "parked on Q<n> — <what waits>"`. The answer resumes it.
- **`midRun: ask`**: ask in the session when the person is there; with nobody there, park.
- **`report: end`**: § 5, held by § 7. **`report: none`**: decisions stay where each command records them.

## 4. When a question may be asked: once, at the start

Everything the policy asks comes in **one batch** at the end of the study, before the first line of code. After it, only
§ 6 stops the run. A sweep's second round of cards goes in the end report: built under `technical: decide`, parked under
`technical: ask`.

## 5. The end report: the run's own decisions, for approval

One report when the run ends, done or parked: every decision it made on its own, then every parked question (in § 3's
form, with what waits on it), then every note under `## Before production` with its example, count and proposal. In the
chat: the decisions numbered, one line each, then "approve all, or send back by number".

It is written in the task file's `## Decisions` ([`task-file.md`](task-file.md)) and copied by
`task-file.py report <file> --record=<folder>` to `decisions.md` in the record folder. A direct run with no task file
writes `ai/runs/<run-id>/decisions.md`.

```markdown
## Decisions
| # | Decision | Kind | Why | Where | Verdict |
|---|---|---|---|---|---|
| D1 | Q4: a split order refunds each part on its own | business | the partial-refund rule (`docs/rules.md` § 3) | `src/refunds/split.ts:40` | awaiting |
| D2 | code-reviewer F1.2: the helper keeps the sibling's rounding | finding | one rounding rule in both sheets | `src/sheets/total.ts:22` | awaiting |
| D3 | `add-index:order_items(order_id)` | technical | the measured plan (`ai/optimize/decisions.md`) | `db/migrations/0042_items_order.sql` | awaiting |
```

- **What goes in:** every pick a stop line would have asked for; every `## Questions` row answered by `the run`, by its
  `Q<n>`; every reviewer finding closed `decided — <reason>`, as `<agent> F<n>`. Not a line the spec states, nor a step with
  one way to do it. Nothing decided: `None: <why>`.
- **Kind** is `technical`, `business`, `finding` or `gate`. **Why** cites the rule, sibling or precedent. **Where** is the
  `path:line`, or `none — <why>`. A decision taken from a card carries its key in backticks.
- **Verdict:** `awaiting`; then `approved <role> <date>`, or `sent back — <what to change>`, which reopens the card
  (`State: returned`) and blocks the close until `· resolved <sha>` names a later commit of this branch that changes more
  than the task file. The person re-reads the row and clears it.

## 6. What always asks, whatever the policy says

Asked, or under `midRun: park` parked with their piece. Never done unasked, decided by the run, or listed as done:

- **deleting or overwriting** data or history: rows, a table, a file a person wrote, a branch, a force push, a hard reset;
- **production:** a deploy, a write to production data, a change to a live system or account, and
  connecting to, or running any statement on, a target that may be production (a host that may alias it, an
  `EXPLAIN ANALYZE`, a live probe);
- **money moved:** a charge, refund or payout on real accounts, a paid service, capacity raised at a monthly cost;
- **a migration that rewrites, locks or cannot undo live data:** applying it to a live database, not writing and testing it;
- **a one-way door:** a public contract changed, the first stored event, any option marked one-way;
- **a gate reserved to a person:** `/add-feature` H1 and H2 at T3 (unless § 8), H3 and H4, and anything the project's own
  rules reserve.

A command's own "asks the user when" list follows this policy, except the items named here.

## 7. The gate

Under `report: end`, `task-file.py check <file> --stage=close --record=<folder>` refuses to close while § 5's list is
missing or incomplete (a `the run` answer, a `decided by the run` line, or a `decided —` finding that no row names), a
sent-back row is unresolved, a row has no reason or names a place that is not in the tree, or the record names no run id. Under
any policy it refuses a close while a question is parked. A direct run is held the same way by `gate-check.py` G1
`decisions` on `ai/runs/<run_id>/decisions.md`.

## 8. Tier gates: `tierGates`

- **`human`** (the default): H1 (the requirements) and H2 (the design and plan) at T3 wait for the person.
- **`brief`**: the approved brief (or, under `plan: no`, the brief with no open question) stands in for H1, and
  `@plan-critic`'s PASS with no IMPORTANT finding for H2. The run records `{gate: H1, by: brief}` and
  `{gate: H2, by: plan-critic}` in `run.json` `approvals[]`, and one `## Decisions` row of kind `gate` naming H1, H2, T3 and
  the tier's reason; the close refuses a T3 card without it.
- **Never under either:** H3 (anything irreversible, § 6) and H4 (the merge) stay with the person.
