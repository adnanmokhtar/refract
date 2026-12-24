---
purpose: The decision every improvement goes through before any code. The measured problem, where the cost is, two or three options with leaving it as one, what it delays, and a recommendation picked by the person or by the run, as askPolicy says.
---

# Decide before you change: evidence, options, then the pick

An improvement is a choice, not a fix with one answer. **No measured problem, no change:** without a number the
recommendation is to measure first, naming the probe.

## 1. When a card is required

Before any code, when the change:
- **adds a moving part** the project does not run today: a dependency, a service, a store, a cache, a queue, a scheduled
  job, a new layer or pattern;
- **changes data at scale:** an index or a migration on a populated table (it existed before the last release, or you
  cannot tell), denormalisation, a materialised view, partitioning;
- **moves responsibilities** across modules, or splits or merges modules;
- **raises capacity or running cost:** replicas, instance size, pool sizes, a paid service;
- **takes a major upgrade** of a library, a framework or the runtime;
- **has more than one reasonable shape** (options that differ in moving parts, cost, risk or undo) when the ask was to
  improve, speed up, scale or clean up.

Not required:
- a security, data-loss or correctness defect with one root fix and no new moving part. When its fix adds one, the card
  gives the options for *how*, without option 0;
- a mechanical, behaviour-preserving move from a closed verb list: a `/refactor` verb, a rename, dead code removed, a
  duplicate merged into its named copy;
- a fix whose root primitive the finding's class already fixes, with no new moving part;
- an index with a measured `WORTH IT` verdict (`/optimize-query`). Applying it to a populated table still stops where the
  applying command stops.

## 2. The problem, measured

The number and its source (a profile, a log, a query plan, an incident, a bill: cite it), the target it misses (budget,
SLO, or the goal the person stated), and the cause, not the symptom; a cause not shown is written `GUESS:`. A number inside
its target is not a problem today. A business need the person states counts as the problem; measure its size before
pricing options.

## 3. Where the cost is: the biggest first

List the top contributors with each one's share ("the order-items query: 400 ms of 4.6 s"). A small share is not
optimised before a bigger one, however easy it is.

## 4. The options: two or three, leaving it among them

**Option 0 is leaving it:** the number today, and at the growth the project expects. Then the simplest option that could
work (an existing primitive, an index, a setting), then the bigger one. Option 0 is dropped only when there is nothing to
leave: a security, data-loss or correctness defect, a new project, or the *how* of a feature already approved. A
performance or capacity finding keeps it, even at MUST FIX.

For each option:
- **Cost:** effort in hours or days, what it adds to run and watch, a month's bill, the migration, and any primitive the
  project does not have yet.
- **Gain:** measured; or `ESTIMATED` with each term cited (calls × time per call × rate); or `unknown` with its probe.
  Never a guessed percentage.
- **Risks:** only those that apply, one line each.
- **Undo:** can it be reverted in a day? A one-way door (stored data rewritten, a public contract, the first stored event)
  says so.
- **Return:** only when cost and gain share a unit; else `return: not measurable — <why>`.

## 5. Impact against effort: one label per option

**Quick win:** closes the gap, or most of the biggest contributor, inside one module with no moving part. **Major
project:** closes it with a moving part, a data migration or several modules. **Fill-in:** low effort, small gain.
**Money pit:** high effort for a small or unknown gain; never recommended.

## 6. What it delays

Name what waits while this is built (`ai/roadmap.md`, the board, the person's list).

## 7. The recommendation

One option, why in one line, and the number or date that would change the decision. On a tie the simpler option wins, and
leaving it beats anything that adds a moving part. Never a technology for being popular or newer.

## 8. The card and the approval

In the person's language. A small decision keeps `Decision`, `Problem`, `Options` and `Recommend`:

```
Decision:      <key> — <title>
Problem:       <the number, its source, the target it misses>  |  unmeasured — first: <probe>
Cause:         <the cause, shown>
Biggest costs: <the top contributors and their share>
Options:
  0. Leave it — <the number now, and at the expected growth>
  1. <option> — cost <effort · new parts · a month> · gain <measured | estimated (terms) | unknown>
     · risk <…> · undo <yes | one-way> · <label>
  2. <option> — …
Delays:        <what waits>
Recommend:     <option> — <why> · revisit when <trigger>
```

**The key is `<change>:<target>`** and is the same in every run and command: `add-index:order_items(order_id)`,
`split-module:src/orders`, `upgrade:react@19`, `add-cache:GET /orders`. A pick is matched to its card by the key, never by a
finding number or the title.

**Who picks is the project's `askPolicy`** ([`ask-policy.md`](ask-policy.md) § 3):
- **`technical: decide`:** the run takes the `Recommend:` option, writes it to the store as
  ``Decision: <option> — decided by the run (askPolicy) · run `<run_id>` · `<key>` ``, builds it, and lists it in the end
  report. A dispatched run does the same.
- **An option that is one-way or costs money every month, and a business card, is asked under any policy** (`ask-policy.md`
  § 6).
- **`technical: ask`, direct run:** print the card and wait for the pick. A sweep shows its cards in at most two rounds:
  before its first edit, and at the end.
- **`technical: ask`, dispatched run** (`drain=1`, `brief=approved`): build the picks already made, hold out each new card
  with the work it would change, finish the rest, and return `NEEDS_INPUT` with the cards.
- **`--yes`** accepts the recommendation only when it adds no moving part and is not one-way.
- **Under `/task`** a card in the approved brief with the same key is already picked.
- **A plan file** never puts an unpicked card's change, or the work it holds, under `## Steps` or `## Outputs`: it is a
  `## Known unknowns` row reading `Decide first:`.
- **Leave it chosen, or all declined:** build nothing, keep the card. A pick that needs a primitive the project lacks
  builds it as part of the option (§ 10).

## 9. Where it is kept, and the check after

| Command | Store |
|---|---|
| `/add-feature`, `/fix-bug` | `ai/runs/<run-id>/decision.md`; under `/task`, the card's `brief.md` |
| `/optimize` | `ai/optimize/decisions.md` |
| `/audit` | `ai/audit/decisions.md` |
| `/upgrade-dep`, `/optimize-query`, `/polish`, and the fixers (`/perf-fix`, `/db-fix`, `/ds-fix`, `/infra-fix`) | `ai/dynamic/decisions-pending.md`, in that file's format, the key in the title; a card with no pick reads `Decision: none yet` and `Status: AWAITING PICK — <date>` |
| `/design-system` | its `specs/<YYYYMMDD>-<slug>.md` |

- **Read every store by key before asking.** A decision already made, built or left as is, is not asked again unless its
  revisit trigger fired. A recommendation is never a pick.
- **Commit the store by name,** with the run's commits or alone as `chore(decision): <key>`.
- **As an ADR** (`ai/decisions/`) when it adds a moving part, moves responsibilities or is one-way: the options become
  `## Alternatives considered`, option 0 included, and the revisit trigger `## Review triggers`. In a feature record it goes in
  `design.md`.
- **After the build** run the same probe and write `after: <number>` beside the card. A gain that did not appear is
  reported.

## 10. A primitive the code lacks: where it goes

First ask: is it in the code?
- **In the code, not declared** → `/setup-project --refine` declares it (refine never writes code). Fewer than three users:
  list it in `ai/declared-idioms.md` first, so refine extracts it.
- **Not in the code** → the command that builds that kind:

  | Missing | Builder |
  |---|---|
  | a token or token scale, an API envelope or error contract, a UI state, a naming convention | `/polish` |
  | the shared wrapper for tables, forms, headers, tabs, filters or buttons; the validation pipeline | `/unify-surfaces`; any other component `/add-component` |
  | a shared helper, hook or service | `/refactor` once there are three copies; a feature that needs it `/add-feature`; else the row stays halted, `below THR-DRY — <n> copies` |
  | a cache, a queue, a client, a store | `/optimize`, or the pack's audit then its fixer, or `/add-feature` |
  | a gate, a validator or a sanitiser for a security finding | `/security-audit` then `/security-fix`; a permission a feature needs `/add-feature` |

- **A card first** (§ 1) when it adds a moving part or has more than one reasonable shape: a first token scale, a first
  envelope, a rename across populated tables.
- **Declared in the same commit** by the command that built it: its line in `.claude/_extracted-idioms.md`, ending
  `[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md`. A permission is data, not a unit: no row. A
  convention `/polish` picks goes to `ai/api-conventions.md` or `ai/schema-conventions.md`.
- **The command that halted does not build it** in its own run. An align phase never changes its oracle
  (`check_oracle_unmodified`): park the row, build and declare the primitive in its own commit, then run the phase again
  from the row (`/align-phase <N> --start-from=<id>`).
