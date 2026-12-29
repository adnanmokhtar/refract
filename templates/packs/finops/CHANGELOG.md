# finops pack — changelog

Release history for `templates/packs/finops/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record.

## 3.1.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 3.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 19,306 words before, 16,239 now.

- Rewritten: `STACK`, `_essentials`, `_examples/cost-architect`, `_examples/cost-reviewer`, `_examples/finops-analyst`, `_examples/finops-principles`, `_examples/unit-economics`, `_topics`, `agents/cost-architect`, `agents/cost-reviewer`, `agents/finops-analyst`, `ai-patterns/commitment-strategy`, `ai-patterns/cost-anomaly-detection`, `ai-patterns/spend-allocation`, `ai-patterns/unit-economics`, `commands/audit-cost-attribution`, `commands/cost-guardrails`, `commands/cost-model`, `commands/cost-review`, `rules/finops-principles`, `skills/allocation-scan`, `skills/candidate-pricing`, `skills/commitment-coverage`, `skills/egress-trace`, `skills/guardrail-scan`, `skills/spend-anomaly-triage`, `skills/spend-path-scan`, `skills/storage-growth-scan`, `skills/unit-cost-probe`.

## 3.0.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/finops-analyst`, `ai-patterns/spend-allocation`, `commands/audit-cost-attribution`, `commands/cost-model`, `commands/cost-review`, `skills/allocation-scan`, `skills/allocation-scan/scripts/allocation-scan.sh`, `skills/egress-trace`, `skills/egress-trace/scripts/egress-trace.sh`, `skills/egress-trace/scripts/flow.py`, `skills/guardrail-scan/scripts/guardrail-scan.sh`, `skills/unit-cost-probe`, `skills/unit-cost-probe/scripts/bill-lane.py`.

## 3.0.0 (2026-12-23)

The pack catches the same classes from far less text.

- **`/cost-review`** holds every class as a short question, grouped by kind of file. Up to about 60 files one reader opens each file whole and puts its group's questions to it, each root, job, overlay, service and language apart; above that the scripts run first and the files are split among at most four readers. New at the end: what the documents promise against the code, and one month, one new customer and one idle night followed through the system.
- **Detectors** are one page each. The search patterns are unchanged and moved to `scripts/<skill>.sh`, over a shared `unit-cost-probe/scripts/cost-lib.sh`; the jq and Python helpers (`guard.jq`, `tags.jq`, `labels.jq`, `flow.py`) are files. Plans kept in the repository are now found without setting a folder. The § numbers, class ids and ledger lines are the same; `bill-lane.py` is untouched.
- **Commands, agents and patterns** say each thing once. No command, agent or skill was removed. The three agents now have a contract block.
- **Fallbacks:** `_topics.md` names the source file of each topic; the copies under `_examples/` are no longer read.
- Descriptions of the commands and skills open with what a person asks for.

## 2.1.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.0.1 — 2026-12-20

- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.0.0 — 2026-10-19

**The finops pack became a detector pack (Track A batch 8).** It owns spend, guardrails, allocation, paid-API frequency, storage growth, egress and the pricing step every other pack's cost candidate passes through.

- **Detectors.** `guardrail-scan` (BG §1–§7), `allocation-scan` (TG §1–§4, DigitalOcean lane), `spend-path-scan` (PS §1–§3, FQ §4–§6; reads ai-engineering `sites.tsv` by header name), `storage-growth-scan` (ST §1–§4), `egress-trace` rewritten (EG §1–§4 + §5 flow-log lane), `candidate-pricing` (§0–§3 the pricing step, §4 PX-1 undated money); `unit-cost-probe/scripts/bill-lane.py` (FOCUS / CUR exports, attribution, reconciliation; 30 self-tests).
- **Commands.** `/cost-review` is the audit (diff default, `--whole-repo`, `--export`, `--flow-logs`); `/cost-guardrails --from-audit` closes findings failing first; `/cost-model` and `/audit-cost-attribution` read the bill lane; three agents in refute / bill-lane roles (topic section lists now match their headings).
- **Rule condensed** to its core (`check-rule-budget`: ~2,156 → ~1,118 tokens; the enforcement list points at the detectors instead of restating them).
- **Selection.** `detect-signals.sh` `paid_api_detected` (a per-call paid SDK, LLM usage, a provider host, a billed-category base URL) gates `spend-path-scan`, and `detect-tracks.sh` selects the pack on a paid API with no IaC. `/audit`'s cost axis dispatches `/cost-review --whole-repo`; infrastructure `iac-cost-scan` §12 (COST-12) is the fallback without finops; observability's cost lines name `candidate-pricing` §0.
- **Fixture `cost-leaks`** (52 static seeds over 26 classes + 8 bill rows + 4 routed, 27 decoys; 52/52 printed after finops C). Precedents `precedents/finops.md` §1–35; proof oracles V570–V589; 7 `ownership.json` rows.

## 1.1.0 — 2026-08-23

**Two-thirds of this pack did not reach a greenfield project, and the one thing it could not say was
"I read no number".**

- **FALLBACK — 11 of 16 topics resolved to nothing.** `_topics.md` declared `fallback:
  stub-from-sections` on all four commands, all four skills, and three of four patterns. Per
  `templates/phases/phase-4.2-apply.md:26` that sentinel "emits a sectioned stub from that topic's
  `sections:` list" — and the four skill topics carried **no `sections:` key at all**, so a no-signal
  project received an empty file. Every one of the eleven is a finished 119–173-line artifact already
  on disk. All now declare their own source as the fallback (`commands/<name>.md`,
  `skills/<name>/SKILL.md`, `ai-patterns/<name>.md`) — the shape step 2 explicitly provides for and
  which `algorithms`, `mobile`, `align`, `learning` and `code-quality` already use. The identical
  defect was repaired by hand in `security` (CHANGELOG 87) and `infrastructure` (CHANGELOG 106); this
  is the third occurrence and no gate catches it. `_topics.md` fallback resolution is unaffected by
  the `references/` framework-name trap — check 3 resolves these paths and they all resolve.
- **`/cost-review` gained a fourth verdict, `UNPRICED`.** The pack was well defended against a
  *fabricated* number — the hand-wave grep, the three labels, five halt conditions — and undefended
  against its mirror image: a diff introducing billed mechanisms, no reachable volume metric, every
  finding correctly marked `UNKNOWN`, and a green `APPROVE` on the verdict line. That is "spend looks
  reasonable" with no number read, arriving through the front door. `UNPRICED — <n> mechanisms fired,
  0 priced; needs <named metrics / billing access>` is now the verdict in that state, `unpriced` is a
  per-mechanism row state that is never collapsed into `pass`, a `Priced: <n> of <n>` line is required
  output, and a hard rule forbids `APPROVE` where a mechanism fired and nothing was priced. This is
  the pack's answer for the case every other artifact halts on — `/cost-review` still runs, because
  the mechanism half of a finding is derivable from the diff alone, and the verdict says which half of
  the job was done. Mirrored into `@cost-reviewer` and its fallback.
- **The three magnitude tiers — `UNKNOWN` is now a last resort.** The command told you to write
  `UNKNOWN — needs <metric>` and never said where to look first. Added a per-mechanism table of the
  volume that sizes each of the eight mechanism classes and where it is reachable from, plus the tier
  vocabulary: **tier 1** a metric measured this run with its window; **tier 2** an exact multiplier
  read out of the diff (a retry cap, a fan-out factor, 730 hours a month, a loop over a
  code-bounded collection) — which needs **no billing access whatsoever** and is a real magnitude;
  **tier 3** `UNKNOWN`. "Retry cap 3 → 10, a 3.3× multiplier on billed calls to this dependency, base
  rate UNKNOWN" is actionable where bare `UNKNOWN` is not, and the multiplier was sitting in the diff.
  Tiers 1 and 2 count as priced. A tier-3 row on a mechanism whose multiplier was a literal is a
  defect in the review.
- **CURRENCY — FOCUS named, checked 2026-08.** The pack carried no stale prices, no instance families
  and no vendor product names (measured: zero matches for any provider or engine token), so there was
  nothing to retract. The cost of that abstention was that "the cost and usage export" could never
  name a column. `STACK.md` now names **FOCUS** (<https://focus.finops.org>, current release 1.4, 17
  conformant vendor exports as of 2026-08) and maps four of the pack's hard rules onto its columns —
  `Effective Cost` vs `Billed Cost` vs `List Cost` vs `Contracted Cost` settles "amortised and
  discounted, never list"; `Commitment Discount ID` / `Status` settles commitment amortisation;
  `Consumed Quantity` vs `Pricing Quantity` settles the usage-type mechanism; `Tags` × `Resource ID`
  settles coverage-by-dollar. Both the version and the vendor list are stated as re-checkable rather
  than as facts.
- **`@finops-analyst`: two thin steps made mechanical.** Step 1 now requires the analysis to state
  *which cost column it read* in the output header — "the bill" is four different numbers and the
  difference is most of this agent's error surface. Step 5 was the thinnest step in an otherwise
  precise method ("produce the tables below"); it now carries the rate/usage/mix arithmetic, with mix
  computed as the residual on purpose, and the rule that a split which fails to sum is itself the
  finding (a grouping is not comparable across the two periods) rather than something to force closed.
- **`commitment-coverage`: "prefer flexible instruments" made decidable.** The line was a real
  decision rule with nothing to apply it to. Replaced with the **denomination axis** — spend-per-hour
  vs resource-quantity vs specific-shape — which is the same axis on every provider under different
  product names, and the rule that follows: commit at the coarsest denomination whose floor you are
  confident in. Deliberately names no vendor product: the report is required to use the provider's own
  product name, mirroring the discipline the pack already applies to prices, so the finding stays
  greppable and this file stays free of anything that goes stale.
- **`spend-allocation`: showback and chargeback are not the same rigour.** Chargeback is a named
  FinOps Framework capability under *Manage the FinOps Practice* and the pack covered only showback.
  Added the promotion rule (re-derive the untaggable bucket and the shared-cost basis as defensible
  allocations first), the dispute path, and the restatement rule, plus a detector for a chargeback
  running on an `ASSERTED` basis.
- **DANGLING CROSS-PACK CLAIM — fixed in two files.** `_essentials.md` and `@cost-reviewer` both
  stated that model/token spend discipline is owned by "the `ai-engineering` pack
  (`ai-cost-discipline`, `ai-cost-tracking`)". Neither artifact exists in that pack: both live in
  `templates/domains/ai/` — a **domain overlay**, a different mechanism with different install
  conditions. ai-engineering's actual coverage is AI-3 / `ai/patterns/llm-gateway.md`. Both files now
  name the real owners, and `@cost-reviewer` reports token spend as *unowned* where a project has the
  model calls but neither the pack nor the overlay — previously both packs' prose implied coverage
  that did not exist. `lint-handoffs.sh` cannot see this class: the claim is a bare artifact name in
  prose rather than a path.
- **DISPATCH — `commitment-coverage` was reachable only from a `## Related` bullet.** `/cost-guardrails`
  needed "trailing spend history … for threshold derivation" as a raw Phase 3 input while the skill's
  own Outputs promised "an expiry calendar for `/cost-guardrails`" that nothing initiated. Added
  guardrail **class 6, expiry notifications** — the only class that fires on a calendar rather than a
  measurement, and the one no detector in classes 1–5 can see coming — which dispatches the skill for
  the calendar and the computed bill increase per entry, with a ledger row, a Phase 6 proof, and a
  coverage count. Phase 3 now dispatches `@finops-analyst` for the trailing history rather than
  retrieving it by hand, so thresholds inherit its normalisation.
- **RULE — 1,727 → 1,589 tok (6,909 → 6,359 chars, −8%).** Deleted `## Review checklist` entirely.
  Measured, not assumed: a scripted map of all nine checkboxes onto the Must / Must-not / Should set
  found a counterpart for every one. Two carried something the body did not — a named owner on the
  idle floor, and the diff-time cost-per-unit threshold breach — and both were folded into the Musts
  they restate (`:23`, `:27`) rather than dropped. `## Enforcement` is untouched: five bullets that
  name mechanisms, the best value in the file. The Must/Must-not sets are untouched at ~38 tok per
  distinct obligation, the tightest ratio in the batch. The fallback lost the same section and gained
  the same two folded clauses, so the pair stays consistent.
- **All three agent fallbacks regained a sibling boundary** (0 of 3 → 3 of 3). Greenfield previously
  installed three cost agents with the routing intact (the frontmatter `Do NOT trigger` clause is
  gated by check 8b) and no statement of who owns what between them. Each now opens `## Related` with
  a compressed `**Boundary:**` line — design-time / diff-time / after-the-fact for the three moments,
  and "you measure, you never propose an architecture change" for the analyst.

## 1.0.0 — 2026-08-20

- NEW pack. The infrastructure pack already ships `/cost-audit` — a point-in-time sweep of existing
  resources for idle, over-provisioned, and forgotten spend. This pack deliberately does NOT
  duplicate it. It owns the *discipline* around that sweep: what a unit costs, whose spend it is,
  what the commitment posture should be, what prevents the next surprise, and the cost lens on a
  diff before it merges. `/cost-audit` stays where it is and is cross-referenced from every artifact
  that would otherwise overlap it.
- agents (3): `cost-architect` (opus — pricing dimensions, driver tree, cost at target and 10×
  target, idle floor, exit cost, the trade-off table), `cost-reviewer` (opus — the missing review
  lens: always-on resources, per-row paid calls, retry and fan-out bounds, cross-zone movement,
  retention and log-volume defaults, scan cost, allocation tags), `finops-analyst` (sonnet —
  mechanical: parse the cost/usage export, group by every allocation axis, compute unit costs
  against the declared model, split deltas into rate/usage/mix).
- commands (4): `/cost-model`, `/cost-review`, `/audit-cost-attribution`, `/cost-guardrails`.
- skills (4): `unit-cost-probe`, `commitment-coverage`, `egress-trace`, `spend-anomaly-triage`.
- rules (1): `finops-principles`.
- ai-patterns (4): `unit-economics`, `spend-allocation`, `commitment-strategy`,
  `cost-anomaly-detection`.
- The pack's central discipline is the three-label rule — every cost figure is `measured`,
  `ALLOCATED (basis: <named proxy>)`, or `NOT DERIVABLE — <instrumentation>`. There is no fourth
  label, and an estimate presented as a measurement is treated as a defect, because a fabricated
  number gets quoted in a planning meeting and outlives everyone who knew it was a guess.
- Boundaries stated in every artifact: `infrastructure` `/cost-audit` owns the resource sweep;
  `performance` owns latency and throughput (the same N+1 is often a finding on both sides — the
  lens that produced it is named); `ai-engineering` owns model and token spend discipline, which
  this pack treats as one more billed dependency; `observability` owns alert routing, which cost
  alerts reuse rather than duplicating; `data-engineering`'s `warehouse-scan-audit` owns the SQL
  that produces warehouse spend, and hands the money total here.
