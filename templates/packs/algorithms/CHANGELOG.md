# algorithms pack — changelog

Release history for `templates/packs/algorithms/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

## 3.1.2 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 3.1.1 — 2026-12-29

- `/analyze-complexity` again lists the places of each group before it answers: the shorter page had lost that line.
- An area is cleared of GE-3 only by a line that keeps it off ±180°; the shorter page never reported one in six runs. Nine runs of the page before 3.1.0 score 0.77, six of this one 0.83.
- CX-3 names the queues that grow with the data.

## 3.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 11,379 words before, 10,052 now.

- Rewritten: `_essentials`, `_topics`, `agents/algorithm-designer`, `ai-patterns/numerical-methods`, `ai-patterns/sublinear-structures`, `commands/analyze-complexity`, `commands/design-algorithm`, `rules/algorithm-principles`, `skills/algorithm-contract-scan`, `skills/complexity-derivation`, `skills/complexity-scan`, `skills/numeric-stability-scan`.

## 3.0.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `commands/analyze-complexity`, `commands/design-algorithm`, `skills/complexity-scan/scripts/algo-sites.py`.

## 3.0.0 — 2026-12-23

The audit, its three detectors, its judge and the derivation page were about 22,000 words, read before a line was judged. Every command, flag, class, `§` number, V-number, verdict and file path a script reads is unchanged.

- **`/analyze-complexity` asks its 27 classes itself,** place by place (each loop, each walk, each search and index, each draw, each coordinate, each statistic, each sketch), after a free first read. Up to about 40,000 words of source: one reader, no helper, no detector page. More: the detectors' scripts first, then the folders, not the classes, split among at most four helpers. One line per finding, opening with the full path.
- **`/design-algorithm`** keeps both modes and every stop line. The fix, oracle and stop line of each class are one table, `complexity-scan/references/fixes.md`. RD-1, RD-2 and GE-1 now carry in that table the STOP the page already stated above it.
- **The three detectors are short.** Their searches moved unchanged to `scripts/<skill>.sh`; analyzer rules and primitives per language to `references/lanes.md`. `complexity-scan/scripts/algo-context.sh` lists entry points and the test harness of a large tree. `algo-sites.py` is untouched.
- **A `--diff` run asks all 27 classes of the changed files.** It used to pick detectors by a word search, so a class that search did not know was never asked.
- **`@algorithm-designer`** keeps its contract and its three modes. The rule is about 220 words.
- **Removed:** `_examples/numerical-methods.md`, a shorter copy of `ai-patterns/numerical-methods.md`; the topic's fallback is now that file.

## 2.1.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.0.3 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.

## 2.0.2 — 2026-12-10

- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.0.1 — 2026-10-19

- `algorithm-designer`'s example findings name illustrative files, not the `algo-defects` fixture's seeded ones (`lint-fixture-leakage.py`).
- `/design-algorithm`'s H1 writes the `--from-audit` report as `<report: ai/audits/DATE-algorithms.md>`: the nested `<…<date>…>` cut the flag short in the generated `docs/CHEATSHEET.md`.

## 2.0.0 — 2026-10-19

**The algorithms pack became a detector pack (Track A batch 8).** Code-quality owns a wrong expression; this pack owns a wrong algorithm — the bound, depth, order, distribution, surface or precision a procedure's contract assumes.

- **Detectors.** `complexity-scan` (CX §1–§6 super-linear work, RC §7–§10 recursion and termination) with `scripts/algo-sites.py` (loop heads paired with collections and caps, `--recursion`; 54 self-tests, run by `test-validators.sh`), `algorithm-contract-scan` (OC §1–§4, RD §5–§7, GE §8–§10), `numeric-stability-scan` (NS §1–§5, SL §6–§7; gated on numeric libraries and anchored calls, not the old word gate that matched ~30 % of a CRUD repo; fixture-measured only).
- **Commands.** `/analyze-complexity` rewritten as the read-only whole-repo audit; `/design-algorithm --from-audit` is the fixer; `@algorithm-designer` judges in refute mode (writes nothing).
- **Ownership.** The pack owns super-linear work (`asymptotic-complexity`): performance `request-path-scan` §11 prints → `complexity-scan` and does not grade when this pack is installed, and grades without it; `memory-growth-scan` §8, `correctness-smell-scan`, `/optimize`, `refactorer`, `perf-audit` and `/audit`'s scale lens route here. Six `ownership.json` rows.
- **Setup.** Still opt-in: `detect-signals.sh` `numeric_or_geo_lib_detected` (manifest numeric / geo / sketch libraries, PostGIS, sketch commands) makes the preflight print a `--include=algorithms` suggestion; nothing auto-installs.
- **Fixture `algo-defects`** (54 seeds, 12 decoys, 8 routed). Precedents `precedents/algorithms.md` §1–40; proof oracles V590–V609.

## 1.3.0 — 2026-08-23

**The pack was reviewed for deletion and kept, on evidence.** Two measurements decided it.
1. Two neighbouring packs were *deliberately edited* to hand this lane over.
   `performance/agents/performance-optimizer.md` routes asymptotic-class CPU defects here explicitly
   ("A hot loop whose fix is an *asymptotic class change* ... is **not** this agent's finding. Route
   it to the algorithms pack"), and `code-quality/agents/refactorer.md` excludes algorithmic change
   from the refactor vocabulary by definition and names `/analyze-complexity` / `/design-algorithm`
   as the destination. Both reciprocal version bumps are recorded in this file's 1.0.0 entry.
   Absorbing algorithms into either neighbour would reverse three intentional boundary edits and park
   a "prove it, don't profile it" engine inside a pack premised on "measure, don't reason".
2. The framing that prompted the review — "a ~1,671-token rule is roughly a fifth of a 910-line pack"
   — compares a token count against a line count. Measured in one unit the rule is ~8.5 percent of
   the shipped pack, and 9th-smallest of the 22 pack rules. There was no budget emergency to solve.
   The pack is also opt-in only (`_registry.md` line 16; `grep -c algorithms scripts/detect-tracks.sh`
   returns 0), so its always-loaded cost is paid solely by a user who typed `--include=algorithms`.

**Rule budget.** `rules/algorithm-principles.md` 1,671 -> 1,369 tok (6,685 -> 5,478 chars, -18.1
percent) — shrunk anyway, because most of it was not doing always-loaded work.
- Deleted the **Review checklist**. Mapping its 7 items onto the 7 Musts returns 5-7 shared content
  words for 6 of them, and the 7th maps onto a Must-not: 7/7 restatement. It also only fires at
  review time, when `@algorithm-designer` — which carries the same discipline — is loaded anyway.
- Deleted the **Related** pointer block (5 lines), folding the one line that prevents lane-poaching
  (the `performance-optimizer` boundary) into Enforcement.
- Folded the three Must-nots that were pure inversions of Musts ("guess complexity", "hand-roll a
  solved classic", "ship a speedup with no proof") into one line, and dropped the Should bullet that
  restated an existing Must-not clause verbatim.
- Dropped the "Prevents the four failure modes" sentence, which re-stated the Hard rule directly
  above it in prose.
- **Sharpened what actually does passive work.** On an ordinary turn where nobody ran
  `/analyze-complexity`, the bullets that change what gets written are "use the proven primitive" and
  "pick the right container". The container bullet now carries its *detection signature* — a
  `.includes` / `.indexOf` / `find` / `in <list>` inside a loop — so it can fire while the code is
  being written rather than only during a later review.
- `_topics.md` `sections:` updated to match (`review_checklist` and `related` removed), so AUTHOR
  mode regenerates the rule with the sections it now has.

**No content defect was found** in `algorithm-designer`, `complexity-derivation`,
`/analyze-complexity`, `/design-algorithm`, `sublinear-structures` or `numerical-methods`, and
nothing else in the pack was edited. Re-derived in `python3` and confirmed correct: the Bloom sizing
`m = -n ln(p) / (ln 2)^2` and its "1M at 1 percent -> ~1.2 MB, 7 hashes" example, the HyperLogLog
standard error `1.04/sqrt(2^b)`, and the Master-theorem cases. Correcting a claim made during review:
`agents/algorithm-designer.md` **does** carry a boundary — "## Boundary — what is mine and what is
not" at line 39, a four-column decision table plus four explicit hand-off rules.

**Not done, and why.** The pack's real defect is that nothing selects it: `scripts/detect-tracks.sh`
has no `algorithms` block, so it is reachable only by a user who already knows the pack's name.
`_registry.md` documents this as deliberate rather than rotted. Adding a detector is the single
highest-leverage change available to this pack and it lives in `scripts/`, outside this lane —
raised as an integrator request instead.

## 1.2.0 — 2026-07-10

- ai-patterns +1: numerical-methods (signal-gated — float tolerance not ==, cancellation-safe
  accumulation, condition-number awareness, money->decimal handoff to business pricing-tax).

## 1.1.0 — 2026-07-09

- rules/algorithm-principles.md: added Should / Review checklist / Enforcement / Related (was Must +
  Must-not only) — brings the rule to the house contract.
- skills/complexity-derivation.md: heading drift fixed to house vocab (Purpose->Premise, When to
  use->When to run, Failure modes->Halt conditions, Cross-references->Related); content unchanged.
- NEW ai-patterns/sublinear-structures.md (kind:pattern, signal-gated on
  streaming/cardinality/sketch evidence) — Bloom/HyperLogLog/Count-Min/reservoir (+
  t-digest/MinHash) with the answer/space/error-mode table, sizing formulas (Bloom m/k, HLL register
  error, Count-Min w/d), when-NOT-to-use, and four cite-or-halt detectors (exact-won't-fit /
  unsized-no-error / wrong-error-mode / sketch-where-exact-is-cheap). Delivers the rule's sub-linear
  budget the pack previously only asserted. Registered in _topics + _essentials.

## 1.0.0 — 2026-06-26

- NEW agent algorithm-designer (model: opus) — the algorithmic/asymptotic specialist. Premise:
  prove-it-don't-profile-it, the-constraints-set-the-budget, correct-first-fast-second,
  use-the-proven-primitive. Owns the two-mode split (design + analysis), the complexity-derivation
  discipline, a detection vocabulary (accidental-quadratic, wrong-container, repeated-recompute,
  sort-in-loop, string-build-quadratic, unmemoized-recursion), and a paradigm/data-structure
  selection method. Mechanical halts (cite-or-halt complexity, correctness-or-halt,
  proven-primitive-or-halt, asymptotic-hot-only).
- NEW command /design-algorithm <problem-or-scope> — model → budget (from scale) → candidates →
  choose (simplest meeting budget, named tradeoff) → prove correctness (invariant + edge-case table)
  → implement with property (vs brute-force oracle) + adversarial tests. Flags: --scale, --budget,
  --candidates, --no-tests, --plan (design-only). Stack-agnostic.
- NEW command /analyze-complexity [<scope>] — derive cited time/space complexity per hot path
  (worst/amortized/expected), run the detection vocabulary, rank the asymptotic wins with tradeoffs.
  Analysis-first; --fix applies only the unambiguous behavior-preserving swaps with tests; --hot,
  --include-cold, --space, --plan. Routes N+1 → performance-optimizer, structure → /optimize.
- NEW skill complexity-derivation — the shared engine: loop-nesting products, divide-and-conquer
  recurrences (recursion tree / Master theorem), amortized (aggregate/accounting), expected-vs-worst
  for randomized/hashed, space (peak alloc + recursion depth + hidden copies). Every bound cites the
  construct it came from; an uncited O(...) is not a valid output.
- NEW rule algorithm-principles (severity: must) — budget-from-scale, derive-and-cite,
  prove-correctness-before-speed, proven-primitive-over-hand-rolled,
  right-container-for-access-pattern, explicit space-time tradeoff, worst-case (+ adversarial for
  hashing); must-nots: guess complexity, over-engineer past budget, optimize cold/non-asymptotic
  paths, hand-roll a solved classic, change behavior under 'optimization', ship fast-without-proof.
- Reciprocal boundary routes added to the named neighbors so the hand-offs are real, not asserted:
  refactorer (code-quality, bumped 1.5.1) now routes algorithmic/complexity-class changes here;
  commands/optimize.md (core) routes complexity-class findings (accidental-quadratic /
  wrong-container / exponential recursion) here rather than absorbing them; performance-optimizer
  (performance, bumped 1.2.1) now routes complexity-class CPU-loop defects here and states the
  boundary as a shared CPU-loop surface arbitrated by asymptotic-vs-constant-factor (not 'loops are
  mine'). The /design-algorithm + /analyze-complexity verification steps (correctness argument,
  property/adversarial tests, complexity guard) are labeled agent-side discipline, not an automated
  gate; --fix carries the honesty footer; --no-tests skips the suite but never the proof.
- Sync chain: _essentials.md + _topics.md (all topics always-on, fallbacks point at live sources —
  no _examples stubs), docs/COMMANDS.md (Other-tracks line), docs/CHEATSHEET.md regenerated (the two
  commands + their flags). Stack-agnostic single-dispatch commands — translated via the generic
  adapter pipeline, no per-pack coverage file (matches performance/database).
