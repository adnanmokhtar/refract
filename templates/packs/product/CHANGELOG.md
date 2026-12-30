# product pack — changelog

Release history for `templates/packs/product/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record.

## 3.1.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 3.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 17,416 words before, 14,934 now.

- Rewritten: `_essentials`, `_topics`, `agents/product-strategist`, `agents/scope-arbiter`, `agents/user-research-synthesizer`, `ai-patterns/acceptance-criteria`, `ai-patterns/opportunity-sizing`, `ai-patterns/problem-framing`, `ai-patterns/research-synthesis`, `commands/audit-requirements`, `commands/define-success`, `commands/frame-problem`, `commands/product-fix`, `commands/synthesize-research`, `commands/to-questionnaire`, `commands/triage-support`, `rules/product-principles`, `skills/acceptance-criteria-check`, `skills/assumption-ledger`, `skills/entitlement-consistency-scan`, `skills/evidence-trace`, `skills/feature-surface-scan`, `skills/launch-readiness`, `skills/tracking-plan-scan`.

## 3.0.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `skills/acceptance-criteria-check/scripts/acceptance-criteria-check.sh`, `skills/feature-surface-scan/scripts/surface-map.py`, `skills/launch-readiness/scripts/readiness-score.py`, `skills/tracking-plan-scan/scripts/event-inventory.py`.

## 3.0.0 — 2026-12-23

Long pages were not read whole, and a plain request often found as much. The method is now short and reads first.

- `/audit-requirements --repo` reads every file whole, notes what is wrong, then puts one page of questions to each kind of file: screens, routes, analytics calls, plan facts, success files, specs and tests. Every confirmed finding is printed with its `path:line`. `--spec`, the flags, class families, scorecard and verdict words are unchanged.
- Search patterns moved from the skill pages into each skill's `scripts/`; the pages say how to read the hits and how to work without a shell. Section numbers are unchanged.
- The surface and tracking scripts also run the inventory they used to leave to the reader, the plan script finds the catalog files itself, and the launch script gives a scorecard with no evidence file.
- The scorecard has 29 rules; older pages said 21.
- `_examples/` is gone: every fallback is the source file itself.
- Agents, commands and patterns are a fraction of their old length. Halts, output blocks and `## Readiness fields` are unchanged.

## 2.3.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.2.1 — 2026-12-20

- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.2.0 — 2026-11-26

**`/define-success --readout` — the review date gets read.** `/define-success` wrote the metric,
the counter-metric, the threshold and the rule before launch, but nothing read them afterwards.
`--readout <slug>` measures both metrics for the window since the change was enabled, with the
saved query. It compares them with the baseline, the target and the rollback threshold, and
applies the rule exactly as written: keep, roll back, or wait for a large enough sample. The
readout is appended to the definition file; the named owner decides.

## 2.1.0 — 2026-11-26

**`/triage-support` — one customer message to a decision.** Nothing in Refract started from a
customer's message. Each one became a ticket for a developer to read, though most are not bugs.
`/triage-support` finds the feature the message is about in the code and sorts it into one of five
kinds, each citing its evidence: BUG (the line and the repro), SETTING OR DATA (the setting and
who changes it), HOW-TO (where the feature is), FEATURE REQUEST (and whether the board already has
it) or UNCLEAR (the questions to ask). It drafts a reply in the customer's language with no
internal detail or promised date, and never sends it. For a bug or a request, it files a card
through `/task add`, with personal data redacted.

## 2.0.0 — 2026-10-19

**The product pack became a detector pack (Track A batch 7).** Before this release it reviewed requirement prose and planned launches, but nothing in it could tell whether a shipped feature was finished, whether the analytics matched the tracking plan, or whether the plans the pricing page sells are the plans the gates enforce.

- **Detectors.** `feature-surface-scan` + `scripts/surface-map.py` (FS §1–§5: a call nobody serves, a route nobody calls, a link to no page, a shipped placeholder, a dead affordance — a join of served routes, client calls, pages and links, not a grep; Nest, Express, FastAPI, Django/DRF with per-method ViewSet expansion, Next/react-router lanes; `--routes-from` for other stacks), `tracking-plan-scan` + `scripts/event-inventory.py` (AN §1–§7: unplanned and never-fired events, name and property drift, an outcome fired before the outcome, duplicates, an untyped channel; SDK, wrapper and object lanes incl. `properties: {…}`), `entitlement-consistency-scan` (EN §1–§6: one plan fact two values, gate keys outside the catalog, plan names in feature checks, entitlements no gate enforces, UI showing what the server refuses, billing wiring).
- **Launch readiness is a scorecard.** `launch-readiness` rewritten over `rules.json` (21 rules) and `scripts/readiness-score.py` (deterministic levels; `UNVERIFIED` never passes); `--repo` scores the repo and every feature with a success file. `acceptance-criteria-check` rewritten (EARS lane + spec-trace lane TR §1–§4; run-ledger story headings are not criteria; the EARS linter falls back to the installed repo baseline).
- **`/audit-requirements`** keeps its name (owner decision O-2) with `--spec` and `--repo` lanes, a class ledger, a refute step and a verdict; **`/product-fix`** (new) closes findings failing first. `requirements-reviewer` has one owner, the delivery pack (the product copy is deleted). Global `/audit` dispatches the readiness lens and `/roadmap` detectors 1/2/6 start from `feature-surface-scan` when the pack is installed.
- **Fixture `launch-gaps`** (pnpm monorepo, NestJS 11 / Fastify + React 19; 59 product seeds over 27 classes, 3 routed, 16 decoys). Precedents `precedents/product.md` § 1–38; proof oracles V409–V429. Pack description 6,020 → 2,897 characters.

## 1.2.0 — 2026-08-26

**The pack could interrogate the person in the room, and had nothing for the one who is not.**

- **NEW `/to-questionnaire`.** Every upstream artifact in this pack terminates in unknowns it cannot
  close: `/frame-problem` labels claims `assumption`, `assumption-ledger` ranks `fatal × high` rows,
  and `templates/snippets/interview-loop.md` closes what the user in the session can answer and marks
  the rest `DEFERRED(<owner>)`. Nothing carried that residue to the named owner. Grepping the whole
  command surface for a question-packaging capability returned one hit, and it was the word used as a
  pejorative inside `/add-endpoint`. The blocked artifact therefore kept its open questions
  indefinitely, which is indistinguishable, to every later reader, from an unknown nobody had looked
  at. The command writes `ai/product/questions/<date>-<slug>.md` and writes pointers back into the
  blocked artifact, so an out-for-answer question stops reading as an untouched one.
- **Three halts, because a questionnaire fails in three predictable ways.** Recipient named as a group
  (nobody answers), more than ten questions (skimmed, then answered in one useless line), and a
  question the repository already answers (Phase 3 drops it and reports the count). The third is the
  cheapest output the command produces.
- **Every question carries a default that fires on the deadline.** A questionnaire without defaults
  converts one blocked decision into an indefinite wait, and the wait is then blamed on the
  recipient. A fired default is appended to `ai/product/assumptions.md`, because a default that fired
  is an assumption the project is now carrying and it needs an expiry like any other row there.
- **Not essential-tier.** It presumes a blocked artifact AND a named person outside the session;
  `--minimal` can assume neither, so it ships in standard mode alongside `/synthesize-research` and
  `/define-success`.

## 1.1.0 — 2026-08-23

**The best-written pack in the batch, and four fifths of it never reached a project.**

- **FALLBACK — 10 of 17 topics resolved to nothing.** `_topics.md` declared `fallback:
  stub-from-sections` on all four commands, all four skills, and two patterns; per
  `templates/phases/phase-4.2-apply.md:26` that sentinel builds a stub from the topic's `sections:`
  list, and the four skill topics carried **no `sections:` key**. Measured content survival to disk
  was **20%** — the lowest of the nine packs audited this cycle, against `algorithms` at 91%. What
  did not arrive: `launch-readiness`'s "run the query now" and its counter-metric-independence check,
  `acceptance-criteria-check`'s four tests, `evidence-trace`'s evidence classes and MISLINKED
  distinction, `assumption-ledger`'s nine categories and cheapest-test ladder, and every command's
  closure gate. All ten now declare their own source as the fallback, as `algorithms`, `mobile`,
  `align` and `learning` already do; survival is 100% and abridgement drift becomes structurally
  impossible. The same defect was repaired by hand in `security` and `infrastructure`; no gate
  catches it.
- **The two reviewers halted on a question the repository answers.** `@requirements-reviewer` and
  `acceptance-criteria-check` both listed *"existing behaviour undocumented for a change to an
  existing surface"* as a halt — refusing to issue a verdict — while running inside a coding CLI with
  the codebase open. The effect was a reviewer sitting beside the answer and returning "existing
  behaviour unstated", which the author then pastes back. Both now **establish the current behaviour
  from the code at `<file:line>` before the first criterion is assessed**, and five of the seven
  review dimensions stop being guesswork: a delta-phrased criterion ("faster than today") acquires a
  bound the moment today's value is measurable; the coverage grid's **migration**, **permission** and
  **error** cells become enumerable from the code that already handles them, so the finding is "the
  spec omits the 409 this endpoint already returns" rather than "errors seem underspecified";
  non-functional volumes come from the schema and the pagination defaults; and a mechanism named in a
  requirement may simply be describing what exists, which only the code distinguishes from smuggling.
  The coverage grid gained a *Today's behaviour (file:line)* column so an unspecified cell the code
  already handles ranks below one nothing handles. Two limits are stated explicitly: the code
  establishes what **is**, never what should be — a requirement is not wrong for disagreeing with it —
  and the spec's silence stays a REQUEST rather than being silently repaired, because the next reader
  will not have done this reading either. The halt now fires only when the surface cannot be
  **located**, i.e. when the requirement has no referent at all. Mirrored into
  `_examples/requirements-reviewer.md`, which is what greenfield receives.
- **DISPATCH — `launch-readiness` was reachable only from a `## Related` bullet.** The pack's
  strongest artifact, and the one gate the neighbouring `business` pack has no equivalent for, had no
  command that initiated it. `/define-success` gained **Phase 7**: dispatch it before the change is
  enabled for real users (not at definition time — it verifies events are *arriving*, which they may
  not be yet), record the scheduled run beside the review date so it is a calendar entry rather than
  an intention, and treat any `blocks launch: yes` instrumentation gap and this dispatch as the same
  piece of work. A gate nobody schedules runs after launch, where `NOT READY` is unactionable.
- **RULE — 1,700 → 1,520 tok (6,803 → 6,083 chars, −11%).** Deleted `## Review checklist` entirely.
  Measured, not assumed: a scripted map of all eleven checkboxes onto the Must / Must-not / Should set
  found a counterpart for every one, and unlike the finops rule none carried an obligation the body
  lacked, so nothing needed folding. `## Enforcement` is untouched — it is the most honest section in
  any rule here (*"these gates are agent-enforced — no external validator checks requirement prose,
  and none is planned"*) and honesty is not compressible. `## Should` is untouched: the smallest
  distinguishable change and the reuse-an-existing-metric-definition lines are load-bearing and appear
  nowhere else. The fallback lost the same section, so the pair stays consistent.
- **`applies-to` corrected.** The frontmatter claimed `product-track,
  every-code-writing-task-in-product`. This rule governs briefs, requirement prose and success
  definitions — not code. Now `product-track,
  every-brief-requirement-or-success-definition-written`, a deliberate deviation with precedent
  (`algorithms` uses `every-algorithm-design-or-analysis-task`, `align` uses
  `every-alignment-sweep`). A rule that mis-declares its own trigger surface invites both
  over-application and dismissal.
- **All four agent fallbacks regained a sibling boundary** (0 of 4 → 4 of 4). Greenfield previously
  installed four product agents with routing intact (check 8b gates the frontmatter `Do NOT trigger`
  clause) and no statement of who owns what between them — four overlapping reviewers with no
  arbitration. Each now opens `## Related` with a compressed `**Boundary:**` line: the strategist
  decides *whether*, the reviewer decides whether what was written is buildable, the arbiter decides
  what fits using the metric the strategist declares, and the synthesizer produces findings at the
  strength the material supports and stops there.

## 1.0.0 — 2026-08-20

- NEW pack. The business pack already covers the spec-to-shipped-feature span: `@business-analyst`
  writes specs, `/analyze-task` and `/expand-task` turn ideas into them, `@business-auditor` and
  `@workflow-integrity` audit what shipped, and `/suggest-features` proposes capabilities from a
  domain checklist. This pack deliberately does NOT duplicate any of that. It owns the span
  UPSTREAM of the spec — problem framing, evidence, requirement quality, scope classification, and
  whether a launch can be judged — plus the one downstream gate the business pack has no equivalent
  for (`launch-readiness`).
- agents (4): `requirements-reviewer` (opus — reviews prose with the severity a code reviewer
  applies to a diff: falsifiability, two-reading ambiguity, solution-in-problem, the eight-cell
  coverage grid, non-functional bounds, traceability, metric linkage), `product-strategist` (opus —
  the mechanism-free problem statement, labelled evidence, the do-nothing baseline, the metric pair,
  kill criteria with an owner), `user-research-synthesizer` (opus — fidelity over narrative: verbatim
  quotes with locators, counts with denominators, observed/said/interpreted labels, disconfirming
  material, and a refusal to upgrade an evidence class), `scope-arbiter` (sonnet — mechanical
  must/should/could/won't classification, one row per item, `must` requiring a stated consequence of
  omission).
- commands (4): `/frame-problem`, `/audit-requirements`, `/synthesize-research`, `/define-success`.
- skills (4): `acceptance-criteria-check`, `evidence-trace`, `assumption-ledger`, `launch-readiness`.
- rules (1): `product-principles`.
- ai-patterns (4): `problem-framing`, `acceptance-criteria`, `research-synthesis`,
  `opportunity-sizing`.
- The pack's central discipline is the label rule, mirroring the finops pack's three-label rule for
  cost: every claim about users is cited, or labelled an assumption, and nothing is ever invented —
  no fabricated quotes, personas, participants, or numbers. "No direct evidence; assumption ranked 1"
  is treated as a better brief than a confident one, because it names what to go and find out.
- Boundaries stated in every artifact: `business` owns the spec and the shipped-feature audit;
  `ui-ux` `@ux-reviewer` owns flow and content review, which is heuristic evaluation and not
  research; `/roadmap` (orchestration) maps intended-but-unbuilt capability from code while this
  pack decides what *should* be intended; `observability` `/add-telemetry` implements the
  instrumentation `/define-success` specifies; `devops` owns deploy mechanics while
  `launch-readiness` owns only whether the launch can be learned from.
