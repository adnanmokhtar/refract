# business pack — changelog

Release history for `templates/packs/business/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

The 1.6.0 entry also carries a **Release narrative**: the `_version.json` `summary` string held a
second, independent telling of the release that had grown well past a one-line stamp. It is
preserved below verbatim and unabridged; `summary` now carries a single line for the current
version.

## 2.8.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 2.8.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 21,338 words before, 14,807 now.

- Added: `skills/ledger-scan/references/stacks`, `skills/pricing-rule-scan/references/stacks`, `skills/tax-invoice-scan/references/libraries`.
- Rewritten: `_essentials`, `_topics`, `agents/business-analyst`, `agents/business-auditor`, `agents/domain-model-auditor`, `agents/workflow-integrity`, `ai-patterns/missing-counterparts`, `commands/analyze-task`, `commands/audit-business`, `commands/business-fix`, `commands/expand-task`, `commands/suggest-features`, `commands/suggest-metrics`, `rules/business-completeness`, `skills/check-business-coverage`, `skills/ledger-scan`, `skills/lifecycle-scan`, `skills/lifecycle-scan/scripts/status-graph.py`, `skills/pricing-rule-scan`, `skills/report-scan`, `skills/report-scan/references/dbt`, `skills/report-scan/references/orm`, `skills/report-scan/references/typescript`, `skills/tax-invoice-scan`, `skills/tax-invoice-scan/references/authorities`.
- Removed, their content is on the page that already said it: `skills/check-business-coverage/references/jvm-go-dotnet`, `skills/check-business-coverage/references/php`, `skills/check-business-coverage/references/providers`, `skills/check-business-coverage/references/python`, `skills/check-business-coverage/references/ruby`, `skills/check-business-coverage/references/typescript`, `skills/ledger-scan/references/go-dotnet`, `skills/ledger-scan/references/jvm`, `skills/ledger-scan/references/ledger-engines`, `skills/ledger-scan/references/php`, `skills/ledger-scan/references/providers`, `skills/ledger-scan/references/python`, `skills/ledger-scan/references/ruby`, `skills/ledger-scan/references/typescript`, `skills/lifecycle-scan/references/go`, `skills/lifecycle-scan/references/jvm`, `skills/lifecycle-scan/references/php`, `skills/lifecycle-scan/references/python`, `skills/lifecycle-scan/references/ruby`, `skills/lifecycle-scan/references/sql`, `skills/lifecycle-scan/references/typescript`, `skills/pricing-rule-scan/references/dotnet`, `skills/pricing-rule-scan/references/go`, `skills/pricing-rule-scan/references/jvm`, `skills/pricing-rule-scan/references/php`, `skills/pricing-rule-scan/references/providers`, `skills/pricing-rule-scan/references/python`, `skills/pricing-rule-scan/references/ruby`, `skills/pricing-rule-scan/references/typescript`, `skills/report-scan/references/calendar`, `skills/tax-invoice-scan/references/go-dotnet`, `skills/tax-invoice-scan/references/jvm`, `skills/tax-invoice-scan/references/php`, `skills/tax-invoice-scan/references/python`, `skills/tax-invoice-scan/references/ruby`, `skills/tax-invoice-scan/references/typescript`.

## 2.7.2 — 2026-12-27

- Changed: `agents/domain-model-auditor` walks what a rule lets through (held 2, sent 3, nothing given back) in numbers, and clears it only
  by quoting the line that judges the extra unit.

## 2.7.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/business-analyst`, `agents/domain-model-auditor`, `agents/workflow-integrity`, `commands/analyze-task`, `commands/business-fix`, `commands/expand-task`, `commands/suggest-features`, `commands/suggest-metrics`, `skills/check-business-coverage`, `skills/ledger-scan`, `skills/lifecycle-scan`, `skills/lifecycle-scan/scripts/status-graph.py`, `skills/pricing-rule-scan`, `skills/report-scan`, `skills/tax-invoice-scan`.

## 2.7.0 — 2026-12-23

A whole-repo audit missed faults in every family at once: a class counted as done after its first hit.
`/audit-business` now reads freely first, then asks its 57 questions on its own page, lists the places each group applies to,
and reports only when every place has an answer. Up to about 60 files one reader does it alone;
above that the scripts run first and the files, not the classes, are split among at most four helpers.

- The six detector pages keep every class, `§` number and V-proof; their search patterns moved unchanged
  to `scripts/<skill>.sh` (`check-business-coverage` also to `scripts/pair-routes.py`), and their stack
  tables to `references/<stack>.md`. Exit 3 is "not run", 2 is "a group is blocked"; neither is "none found".
- The four agents, five other commands and `missing-counterparts` are about a third of their length, with
  the same stops, registers, output fields and decisions left to the owner.
- `_examples/` is gone: `_topics.md` falls back to the sources.

## 2.6.0 — 2026-12-22

A story written as prose was approved and then argued about: its reader could not tell which sentence
was the rule. Written as numbered rules first, the same story was confirmed point by point.

- **`/analyze-task`, `@business-analyst`:** a `Rules` section, always present, before the stories: one
  "if …, then …" sentence each, numbered, the added or changed ones marked *(new)*, then cases with
  names and numbers (`templates/snippets/user-story.md`). Every criterion names its rule; Phase 6
  check 1 halts on a rule no criterion checks and on a criterion with no rule.
- **`--to-board`:** each card carries the rules its story owns, their cases and the criteria.
- **`/expand-task`:** a `Rules` section when the task changes what a user may do. The `_examples/`
  fallbacks of `/analyze-task` and `@business-analyst` carry the same sections.

## 2.5.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.4.0 — 2026-12-21

- **Reviewers end with their findings object under a run record:** `@domain-model-auditor`: each one's own `## Output` now says that a brief naming a `run_id` (a `/task` card) is answered with one `refract/findings/v1` object last in the final message (lens `domain`), and the `_examples/` fallback carries the same clause. A brief that forgot to ask for it used to get markdown, which `persist-review.sh` ignored in silence and the card's check then refused as "no stamp"; now the hook records "returned no findings object — dispatch it again".

## 2.3.1 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.
- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.3.0 — 2026-12-19

Questions reached the product owner whose answer stood in the files they had sent.

- **`/analyze-task`, `/expand-task`:** a question is written only with the nearest sentence found and
  why it is not enough, then read by a second reader who gets the sources and the bare question
  (`study-before-build.md` § 6, `question-second-reader.md`), and held by `questions-check.py`.
- The study counts what already exists and checks every action on a record, not its creation alone.

## 2.2.0 — 2026-12-10

A product owner's file is the spec, and lines of it were lost between the study and the build.

- **`@business-analyst`:** reads the idea as its product owner would (study-before-build § 2b); writes a `Requirement list` (`R<n> · § · one rule × one door · open`) that every AC cites; MUST / SHOULD / NICE orders the work and never drops it; "Out of scope" needs the spec line or the owner's answer that excludes it; an unknown role or NFR is settled from the code, today's rules and a precedent before it becomes a question.
- **`/analyze-task`, `/expand-task`:** the study names § 2b; a spec-backed brief writes `requirements.md` beside it.
- **`@business-auditor`:** a card's requirement list is the audit's rows; `NOT WALKED` and `MISSING` lines go back to the caller as questions.
- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.1.1 — 2026-11-28

The team reads the card, and a plan on it confused them: a tester tested the plan instead of the
product. `/task` now writes only questions, one-line answers and test steps on a card.

- **`/analyze-task --to-board`** and **`/expand-task --to-board`** post no Plan, Answer or ✓
  comment. Each card's approved brief is written to `ops-local/refine/<card-key>/brief.md`, with
  the OK as its approval, and pushed to the project's `task-briefs` branch
  (`task-briefs.py push`), so any machine reads the same brief.
- **`/analyze-task`** adds a spec to an existing card by recording its path in that card's brief
  and setting it back to `awaiting approval`, not by posting a comment that `/task` would read back
  as a human requirement. A filed card's description carries the story and its acceptance
  criteria; its brief stays in `brief.md`.

## 2.1.0 — 2026-11-26

Measured on a real board (40 cards): the questions came after the build, cards missed the other
places a change applied, and a sister integration was redesigned instead of copied. The owner also
found that `/analyze-task` could not run at all in a project with no `specs/` folder.

- **`/analyze-task`** studies what exists before writing a story (`study-before-build.md`):
  - the area's rules in `ai/business-rules.md`;
  - the code and the precedent to follow;
  - every portal, role, list and export the change reaches;
  - existing data or new only;
  - conflicts with today's rules.

  The findings land in a `What exists today` section and in one list of questions. It searches the
  board for the same item first. With no `specs/`, it uses the pack's spec shape instead of
  halting. **`--to-board`** files the stories as cards, through `/task`'s add mode.
- **`/expand-task`**: the same study, the same no-`specs/` fallback, and `--to-board`.
- **`@workflow-integrity`, `@domain-model-auditor`, `@business-auditor`** read
  `ai/business-rules.md` first:
  - a behaviour a recorded rule asks for is not a finding;
  - a diff that changes a rule without updating the rules files is.
- **`/suggest-features`** ranks this business's own signals (goals, recorded rules, what customers
  and staff keep asking for on the board) above the domain checklist. A checklist-only item is
  listed apart.

## 2.0.1 — 2026-10-19

- `business-auditor`'s example finding names an illustrative controller, not the `backend-defects` fixture's seeded one (`lint-fixture-leakage.py`).

## 2.0.0 — 2026-10-19

**The business pack became a detector pack (Track A batch 7).** Other packs detect the shapes — a float, a missing CHECK, a race, a swallowed FSM event. None could decide which rule the code must obey. This pack now owns the rule and ships it as registers (money policy, tax policy, metric definitions, the reconstructed lifecycle graph, the invariant register) that the shape owners read as their oracle.

- **Detectors.** `pricing-rule-scan` (renamed from `pricing-tax-audit`; MP §1–§3, PR §4–§9, BL §10–§13), `tax-invoice-scan` (TX §1–§6, IV §7–§11; CI-validator lane reads `.github/workflows` with `--hidden`), `ledger-scan` (LG §1–§7, FR §8–§10, DM §11–§12; Django `CreateModel` lane), `report-scan` (RP §1–§7, BT §8–§9), `lifecycle-scan` + `scripts/status-graph.py` (LC §1–§6: enums, CHECKs, FSM libraries and status writes into one graph; machine-scoped declared edges, computed enum keys, django-fsm source lists, map-driven writes; 42 self-tests) and `check-business-coverage` rewritten (CY §1–§6).
- **`/audit-business`** is the whole-repo audit (class ledger, three judges, `@verifier` on every kept BLOCKER/HIGH, verdict); **`/business-fix`** (new) closes findings failing first. `audit-funnel-completion` is folded into `/suggest-metrics --funnel`.
- **Cross-pack:** code-quality `correctness-smell-scan` §4 reads the money policy; database `schema-integrity-scan` §11 reads the tax policy's jurisdiction; backend `state-transition-scan` reads the lifecycle graph and `/backend-audit` routes business-rule rows; global `/audit` gains the business row; the eight domain overlays corroborate the detectors instead of detecting.
- **Fixture `business-rules`** (NestJS 11 + Django 5 commerce platform; 114 business seeds over 57 classes, 12 routed, 37 decoys). Precedents `precedents/business.md` § 1–46; proof oracles V450–V489.

## 1.7.0 — 2026-08-23

FIXED (the gate that never reached greenfield)
- **All three gate-bearing artifacts shipped a fallback that DROPPED the gate.** `_examples/` is
  copied verbatim when extraction finds no signal, and on greenfield it is the ONLY path — so a new
  project received the discipline's shell without its enforcement. Measured before repair:
  `workflow-integrity` 54L/188L with the whole `$-conserve` money-conservation battery absent and a
  verdict enum missing "conservation unproven"; `domain-model-auditor` 55L/192L missing premise (e)
  (a cited guard is the FLOOR, a probed guard is the BAR) and the register's `Edge-proof` column
  entirely; `pricing-tax-audit` 62L/178L with the whole `UNVERIFIED (N unproven)` state gone, so a
  pure shape check could print `clean`. All three gates restored, compressed, in the fallbacks.
- **`/suggest-metrics` and `/suggest-features` declared `fallback: stub-from-sections`.** On
  greenfield they materialised as three empty headings — losing all three recommendation gates, the
  reverse `defer-capability` gate and the `→ Spec it` pipeline that IS the command. Both now declare
  source-as-fallback (`commands/<name>.md`), the shape `phase-4.2-apply.md` step 2 provides for and
  the security pack already used to repair the identical defect twice.
- **`@workflow-integrity` and `@domain-model-auditor` were unreachable.** The rule and the pattern
  both promised them; no command dispatched either. `/audit-business` now dispatches all three
  agents as three named axes and reports coverage per axis.
- business-completeness: `/business-flow-audit` appeared exactly once in the whole repo — in the
  rule that cited it. Deleted; the real commands are named instead. The undated
  `TODO: validator at scripts/audit-business-flows.sh` (a file that does not exist, and the only
  `TODO: validator` line in `templates/packs/`) deleted — an undated TBD in an always-loaded rule is
  what `doc-principles` forbids. Empty `## Related` heading whose body read "(Cross-references in
  the rule body above.)" deleted.
- Unsourced magnitude removed: "wording shifts conversion 5-15%" had no source. The Should now says
  to measure the lift on this product rather than import a figure.
- `missing-counterparts`: "Apple requires account-delete since iOS 16" (twice) was wrongly framed —
  App Store Review Guideline 5.1.1(v) is unconditional and not keyed to an iOS version. Now quotes
  the guideline and cites it.
- Stack leakage in fallbacks the sources had genericised: `StripeService.changePlan`
  (`_examples/audit-business.md`), "also integrate Stripe" (`_examples/business-analyst.md`),
  "Postmark dashboard" (`audit-funnel-completion`).

IMPROVED (correct, but not doing its job)
- **business-completeness rule: 2156 -> 1479 tok (-31%).** Three mega-Musts were prose précis of
  agents that ship in full and end by naming them; each is now the obligation + its trigger. The
  six-item failure history MOVED to `ai-patterns/missing-counterparts.md` (a verified
  unconditional-ship destination) and became a two-column table of what each half-cycle COST — the
  part that actually teaches. Review-checklist rows that restated the mega-Musts collapsed to one
  line each and now demand a cited verdict.
- **`@business-auditor` printed `Completeness: <N%>` with no computation rule anywhere in the
  file** — no denominator, no method — while both its siblings compute their header coverage from a
  register. Replaced with a cycle register: one row per forward action, evidence per row, and
  `NOT WALKED` rows that STAY in the denominator (dropping them is how an audit of half a feature
  reports 100%).
- **`check-business-coverage` demanded concrete paths in its Premise and then printed bare
  checkmarks** — the exact thing its pack-mate `pricing-tax-audit` bans. Every matrix cell now
  carries the route/click-path that makes it true, MISSING states what was searched, and severity
  cites the regulation (GDPR Art. 7(3) quoted and linked).
- **`audit-funnel-completion` forbade unbacked lift figures and then demonstrated one**
  ("34% -> 55%... +21pp"). A lift is now reportable only as observed (cite the experiment), bounded
  (the arithmetic ceiling, showing its inputs), or unquantified — never a point forecast.
- **`@business-analyst` listed ONE sibling of four.** Now states the boundary against all three
  post-ship auditors, and gained a `Lifecycle & invariants` spec section — because those auditors
  can only grade what the spec named, and an invariant left implicit becomes an
  `enforced-where: NOWHERE` BLOCKER discovered after the code exists.
- `/analyze-task`: measured 10 bullet pairs at Jaccard >= 0.30 across Hard rules / Failure modes /
  Phase 6. Phase 6 became a mechanical run-this table, Failure modes became the five ways a spec
  passes every check and is still wrong. Now 3 pairs, all the legitimate obligation-to-check link.
- `/expand-task`: `## Gotchas` deleted — 4 of its 5 bullets restated a Hard rule or Failure mode
  (0.77 / 0.55 / 0.28 / 0.17). Hard rules now cite `/analyze-task` for the shared spec contract and
  keep only what is different about an expansion.
- `/audit-business` gained `INCOMPLETE — <axis> not audited`. `COMPLETE` over an un-audited axis is
  indistinguishable, to a reader, from a clean audit of all three.

FIXED (integration pass, same release)
- **`_examples/analyze-task.md` kept the pre-release Phase-6 bullet list.** The source replaced it
  with an ordered 8-row HALT/re-emit table this release. The fallback's bullets kept most of the
  enforceable substance but lost the **run order**, the **HALT-vs-re-emit distinction** for rows
  5-8, and **row 5 entirely** — exactly one section holds confirmed answers, named `Resolved
  decisions`, with no answered question still phrased as open. That is the sibling-shape-drift check
  this command's premise, its `--resume` contract and its failure-modes list all name; Phase 6 was
  the only place that actually *ran* it, and greenfield did not get it. Table restored,
  verbatim-abridged.

## 1.6.0 — 2026-07-11

- NEW command /suggest-features (business pack) — whole-product capability gap analysis wired to
  business-domains/<domain>/feature-checklist.md: detect domain -> inventory the product's actual
  capabilities from code -> diff -> WRITE ai/business/feature-recommendations.md with
  analyze-task-ready blocks (closure verbs recommend-capability / complete-capability /
  defer-capability). Each block carries a copy-paste /analyze-task line so analysis flows into
  /analyze-task (spec) -> /add-feature (build). Reverse gate flags over-builds to defer.
- Sync: _topics.md (command entry), _essentials.md (commands + rationale), docs/COMMANDS.md business
  track. Completes the pair with /suggest-metrics (measure) as /suggest-features (build).

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

New /suggest-features — the capability arm + the analysis->implementation pipeline. Analyzes the
whole product against its domain feature-checklist and WRITES
ai/business/feature-recommendations.md: the missing high-value capabilities, each
'analyze-task-ready' (what/why/touches/have/warrant + a copy-paste /analyze-task line) so you pick
one -> /analyze-task writes a buildable spec -> /add-feature implements it (the spec->build seam, no
re-deriving). Also flags over-builds to DEFER (not just pile on). Together with /suggest-metrics
(what to measure) it completes the pair: /suggest-features = what to build. Breadth counterpart to
/audit-business (one feature deep); recommends + writes buildable candidates, does not build.

## 1.5.0 — 2026-07-11

- NEW command /suggest-metrics (business pack) — domain-aware dashboard-KPI coverage: detect domain
  -> inventory shown metrics -> diff vs the six-category decision-metric set -> recommend missing
  high-value metrics prioritized by decision-leverage x computability, with closure verbs
  recommend-metric / upgrade-count-to-rate / pair-metric / flag-vanity /
  name-missing-instrumentation. Every recommendation carries a decision, a formula, and a data
  source (have-data / needs-instrumentation) or it is dropped.
- Sync: _topics.md (command entry, fallback stub-from-sections), _essentials.md (commands list +
  rationale), docs/COMMANDS.md business track. The metrics arm of business-completeness; hands off
  to /add-feature + backend + /add-telemetry.

## 1.4.0 — 2026-07-10

- pricing-tax-audit Edge-correctness probe: a 9-property money/quantity battery (zero · max ·
  negative · multi-currency · rounding boundaries).
- domain-model-auditor: invariant edge-rejection proof; workflow-integrity: money-conservation probe
  (full reversal restores exact charged cents) on money-moving edges.

## 1.3.0 — 2026-07-10

- agents +1: domain-model-auditor (opus) — aggregate/invariant structure + invariant-enforcement
  register (consumes learning's extract-domain-entities-deeply); skills +1: pricing-tax-audit —
  money-math correctness (integer/decimal money, rounding, tax jurisdiction, currency, idempotent
  metering).

## 1.2.0 — 2026-07-09

- agents +1: workflow-integrity (opus) — audits an entity's lifecycle STATE GRAPH (reachability,
  terminal states, illegal/unguarded transitions, per-transition
  auth/audit/idempotency/concurrency), reconstructed from code. The state-graph counterpart to
  missing-counterparts' cycle-pairs. Backing MUST/SHOULD in business-completeness.
