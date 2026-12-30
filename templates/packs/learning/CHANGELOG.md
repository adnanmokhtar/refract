# learning pack — changelog

Release history for `templates/packs/learning/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

Some versions also carry a **Release narrative**. This pack kept a second, independent telling of
each release inside the `_version.json` `summary` string, and every release appended to it, all on
one JSON line. Each telling is preserved below under the version it describes, verbatim and
unabridged.

Headings carry the `released` date recorded for that version. A few early versions were only ever
described in the `summary` narrative and never had a dated `changelog` block — those headings have
no date, which is the honest state of the record rather than an omission.

## 2.4.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 2.4.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 23,695 words before, 21,816 now.

- Added: `skills/extract-field-facts`.
- Rewritten: `_essentials`, `_topics`, `agents/convention-drift-detector`, `agents/knowledge-curator`, `agents/pattern-emergence-watcher`, `commands/audit-knowledge`, `commands/detect-drift`, `commands/eval`, `commands/learn-from-task`, `commands/promote-decision`, `commands/promote-pattern`, `commands/recall`, `commands/refresh-knowledge`, `skills/apply-pack-adaptation`, `skills/apply-pack-adaptation/references/anchor-block-shapes`, `skills/apply-pack-adaptation/references/refine-and-adapters`, `skills/compute-anchor-density`, `skills/context-load-scan`, `skills/decision-record-scan`, `skills/extract-architecture-deeply`, `skills/extract-base-class-idiom`, `skills/extract-business-context`, `skills/extract-codebase-overview`, `skills/extract-conventions-emerging`, `skills/extract-domain-entities-deeply`, `skills/extract-failures-from-history`, `skills/extract-flows-deeply`, `skills/extract-hotpaths`, `skills/extract-project-context`, `skills/knowledge-fact-scan`, `skills/knowledge-ref-scan`, `skills/memory-hygiene-scan`.
- Removed, their content is on the page that already said it: `ai-patterns/setup-quality-scoring`.

## 2.3.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/pattern-emergence-watcher`, `skills/context-load-scan/scripts/load-budget.py`, `skills/decision-record-scan/scripts/adr-index.py`, `skills/extract-base-class-idiom`, `skills/knowledge-fact-scan/scripts/knowledge-facts.py`, `skills/knowledge-ref-scan/scripts/knowledge-refs.py`, `skills/memory-hygiene-scan/scripts/sink-audit.py`.

## 2.3.0 — 2026-12-23

Long pages were not read whole, and a plain request often found as much. The method is now short and reads first.

- `/audit-knowledge` reads every knowledge file whole and checks each claim against the code, the settings and the other files.
- Search patterns moved into each skill's `scripts/`.

## 2.2.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.1.3 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.

## 2.1.2 — 2026-12-10

- **`/detect-drift`, `/refresh-knowledge`:** commit first, or a fresh worktree; never `git stash`.
- **`/promote-pattern`:** the project's auth rule, else `ai/conventions.md`; no pack ships `.claude/rules/auth.md`.
- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.1.1 — 2026-12-10

- **`@convention-drift-detector`:** a technical `FIX CODE` row is fixed in the same pass, in its own commit; one that would change a business rule goes to the caller as a question; only what cannot be done now goes to the drift log.

## 2.1.0 — 2026-11-30

A project wrote its performance rules straight into `ai/_convention-cheatsheet.md`. That file is derived from `ai/conventions.md` and capped at one screen, so the next regeneration would have deleted every rule, and KN-13's fix ("regenerate the derived copy") would have done the same.

- **`@knowledge-curator` § 8** diffs a derived file against a fresh projection of its source before regenerating. Lines the file carries and the source lacks are folded into the source first: a rule into `ai/conventions.md`, a decision into its ADR home, a correction into `corrections.md`. A line it cannot place is asked about, and the file is left alone until then.
- **`knowledge-fact-scan` KN-13** and **`/refresh-knowledge`** name the fold as the fix for a hand-edited derived file, so neither regenerates a rule away.
- The cheatsheet stub (repo baseline) says where a new rule goes: `ai/conventions.md`.

## 2.0.1 — 2026-10-19

**Phase 6: one `knowledge-curator`.**

- The repo-baseline twin of `knowledge-curator` is removed. This pack's agent is the only file with that name, so which one a project gets no longer depends on install order.
- Existing installs: `/setup-project --refresh` (`scripts/retire-merged-agents.sh`) moves an unedited copy of the baseline twin to `.claude/backups/retired-agents/` so this pack's agent installs. An owner-edited copy is kept and reported.

## 2.0.0 — 2026-10-19

**The learning pack became a detector pack (Track A batch 7).** It wrote the AI knowledge layer and graded it by model judgement; nothing could tell an agent that `CLAUDE.md` names a path that no longer exists, a fact the lockfile contradicts, a stale derived file, a memory sink its consumer cannot read, or an ADR index out of step with the files.

- **Detectors** (each with a stdlib engine and `--self-test`): `knowledge-ref-scan` + `knowledge-refs.py` / `kn_common.py` (KN-01–05, 15; case-exact path resolution), `knowledge-fact-scan` + `knowledge-facts.py` (KN-07–09, 11–14; port keys, paragraph-copy hashes), `memory-hygiene-scan` + `sink-audit.py` (KN-20–27, 36; declared sink formats incl. bold fields), `decision-record-scan` + `adr-index.py` (KN-28–29; the ADR home is detected, never assumed), `context-load-scan` + `load-budget.py` (KN-19, 31–33; KN-34/35 handed to security).
- **`/audit-knowledge`** is read-only (KN class ledger, refute, verdict); **`/refresh-knowledge --from-audit`** closes findings failing first; `/promote-decision`, `/learn-from-task`, `/eval`, `/detect-drift`, `/promote-pattern` and `/recall` rewritten; `knowledge-curator` gains modes and its baseline twin is regenerated. Learning owns dead references in agent-facing knowledge; documentation owns human docs (owner decision O-1).
- **Cross-pack and baseline:** `apply-anchors.sh` re-anchors on profile changes and no longer writes framework paths into installed headers; the session-start hook reads each sink's declared shape and says `format not recognised` instead of a silent 0; the setup audit's C2f settles freshness by an extraction content stamp (`extract@<8 hex>`) and no longer warns on pack mtimes; Phase 4.7 appends failure themes to `ai/failures/_index.md`; security `sast-scan` and `secret-scan-method` scan AI context files.
- **Fixture `stale-knowledge`** (59 seeds over 27 classes, 7 routed, 26 decoys; 58 of 59 printed by the engines). Precedents `precedents/learning.md` § 1–33; proof oracles V490–V509.

## 1.5.2 — 2026-10-18

- `/detect-drift` Phase 4 runs align's `convention-oracle` when align is installed and maps AL-02/03/04 onto its four outcomes. align's own skill was renamed `align-detect`, which had been hiding this command.

## 1.5.1 — 2026-10-15

**`extract-codebase-overview` Step 4 states the module path's base.** A module's path is relative to the repo root with the member root included (`apps/api/src/modules/orders/`, not `modules/orders/`). In a monorepo a member-relative path was a plausible output, and `ai/modules.md` plus the `module-boundaries.sh` hook read paths from the root, so no written file mapped to a module.

## 1.5.0 — 2026-08-23

**`/refresh-knowledge` did not re-extract.** Its Phase 3 read "Re-run Phase 2 detection from
`/setup-project` … Walk one full module per layer (controller → service → repo → entity → test)" —
which is verbatim the pre-oracle procedure `extract-codebase-overview` was created to replace
(that skill's own line 10 says so). The command named zero skills and zero agents, and wrote none of
`_extracted-codebase.md` / `_extracted-idioms.md` / `_extracted-business.md`. So a refresh rewrote
`codebase-profile.md` and `ai/conventions.md` — with a fresh date — while the oracle every Phase-4
generator reads stayed at the commit it was last extracted from. Worse: because the file was never
touched, its `approved_hash:` never mismatched, so `/setup-project-health` check 9 reported the stale
oracle **healthy**. The pack's own approval machinery certified it. Nine artifacts across the pack
told users this command re-ran the pipeline; it is now the command those nine describe. Phase 3 invokes
`extract-codebase-overview` (chaining `extract-business-context` at its Step 13) and
`extract-base-class-idiom`, preserves the approval stamp verbatim so the mismatch DOES fire, and
diffs oracle-against-oracle for coverage, provenance and `[CONTESTED]` deltas the profile diff cannot
show. Phase 5 also dispatches `pattern-emergence-watcher` instead of authoring `learned-patterns.md`
inline past the agent's Rule-of-Three floor. Separately: Phase 5 said "Replace
`.claude/codebase-profile.md` with `.codebase-profile.md.new`" — a path Phase 4 never wrote
(`claude/` was missing).

**`[CONTESTED]` was produced correctly and consumed by nobody on the path every project takes.**
Round one emits `[CONTESTED: kebab 6/10, snake 4/10]` into `_extracted-codebase.md § Conventions`.
Grep found exactly one consumer repo-wide: `phase-4.7-deep.md`, whose frontmatter is
`applies-to-modes: [REFINE]`. On a plain CREATE / ENHANCE / REFRESH run the split was measured, cited
and dropped. And even in REFINE, where `## Unsettled conventions` does get written,
`convention-drift-detector` read `ai/conventions.md` with zero knowledge of either marker — so its
Pass 1 flagged the 40% minority as `code-vs-rule` → FIX CODE. The one agent in the repo whose job is
to say "fix this code" was the one agent the marker could not stop. It now builds a contested set from
**both** sources before Pass 1 (the oracle grep covers projects that never ran `--refine`), and a
contested category is `ambiguous` by halt, never `code-vs-rule` — one row per category, not one per
file. `/detect-drift` reads the same set. New `§ Contested categories` names the third state
explicitly beside ABSENT and SETTLED.

**Extraction that overstated its own confidence.** `## Cross-cutting concerns` — the section that
emits `multi-tenant: **confirmed**`, the strongest word in the oracle — had no row in the Step 2.5
per-section denominator table, so it was outside check 7 entirely; its only guard was "cites ≥2
corroborating files". Two files out of 412 is not confirmation of a repo-wide property, and nothing
computed the ratio. `## Anti-patterns observed` was outside it too, emitting counts with no
population ("47 `console.log` calls" reads as an emergency at 60 files and as noise at 4,000). Both
now have denominator rows. Step 9's verdict is a closed three-word grammar — `confirmed` / `partial` /
`not-detected` — with `<matched>/<present>` printed, and `confirmed` on a *pervasive* property
requires `matched == present`; `partial` is the useful verdict a bare `confirmed` was destroying.
Check 7 gained two bullets: the `none declared → must be 100%` cap cell is now **enforced** (a
disclosed short walk on `## API surface` used to pass — Step 7 said so about itself), and its one
non-arithmetic bullet got a closed trigger-word list so "every generalizing claim is marked
`[inferred:]`" stops being the model grading its own prose.

**Three markers produced and never read.** With `[CONTESTED]` above, two more: **`MEDIUM`** was an
orphan tier — of six round-two skills only `extract-failures-from-history` declares it, and
`compute-anchor-density § Step 4` said "only count if the upstream extraction is **STRONG**", so a
project with one verified failure theme (diffs read, SHAs cited) scored **0** on `failure-theme`,
identically to a project with none. The rule is now STRONG-or-MEDIUM, WEAK excluded. And
**Specificity** — axis 4 of the anchor score — was a nine-string blocklist starting at 25, so
"Follow the team's established patterns for this layer" hit none of them and scored a perfect 25. It
was the one axis satisfiable by writing *more confident* prose, which inverts the rubric's whole
purpose: `6 identifiers + 5 paths + 0 signals + 25 = 75 = ANCHORED`, permanently skipped by 4.6-DEEP
having consumed zero deep signal. It is now a positive test — the fraction of the block's
*directives* that name a verified identifier, path or extracted number. Confident prose with no
referent scores 0.

**Two gates that no run could fail.** `extract-hotpaths` STRONG required "≥ `top_n/2` paths with
`n_plus_1_risk` ≥ **low**" — but `low` is what a path scores for having been scored, so the gate read
"half the paths were looked at" and every run that ran passed it. Now medium-or-high with the
loop-over-query site cited. `extract-architecture-deeply`'s gate was four bare counts while all the
rigour sat in the worked example above it; the example's citation standard moved into the gate, and a
`not detected` concern counts toward the threshold only when the greps that looked for it are named.

**The `_examples/` directory is gone — 1,632 lines deleted, and with them a whole drift class.**
All eight fallbacks were 94-99% body-identical to their sources; five declared themselves literal
copies via `generated-from:` headers and stayed in sync, and the three without the header had
silently drifted. `extract-flows-deeply` and `extract-hotpaths` had both dropped
`## Where the output lands` — the only place naming `ai/business-flows.md` and
`ai/patterns/parallel-io.md` as their destinations — so the shipped extractor did not know where to
write. `setup-quality-scoring` had dropped its entire `**When NOT to apply**` block, including
"scores are intra-project signals, not benchmarks". And `extract-flows-deeply` had re-introduced
`*_e2e.spec.ts` / `*_integration_test.py` / `Sentry` where its source had been generalised to
`<test-ext>` and "the project's APM tool" — stack leakage aimed squarely at greenfield projects,
which receive the fallback **and nothing else**. `validate-pack-consistency.sh` was green throughout
(check 8b's protected set does not cover those sections; `audit-stack-leakage.sh` read `.ts` + `.py`
as diversity). These artifacts are the *engine*: they ship byte-identical to every project in every
mode, so a twin could only ever be a literal copy carrying a standing re-cut obligation. All eight
topics now name their source in `fallback:` — the shape the pack's other sixteen topics already used
— which `phase-4.2-apply.md § 4.2-AUTHOR` step 2 copies identically. `_topics.md` records the policy.

**Consolidation and dead weight.**
- `extract-project-context` **Path A deleted**. Its gate was "a repo exists but has zero source
  files"; its step 5 ran business-domain and technical-signal detection, which read source files —
  unreachable under its own precondition. Its steps 6-7 wrote seven `ai/` targets
  `extract-business-context` + Phase 4.7b own, the collision the file's own scope boundary forbids.
  The mining worth keeping (README / manifest / git / siblings) is now Step 0 and runs whenever those
  signals exist. The skill writes the three files its frontmatter claims, and no others.
- `/audit-knowledge`'s six restated curator duties **deleted** — including a second independent copy
  of "`ai/` ≤ 50 files, each ≤ 300 lines". It keeps what is genuinely its own: full-sweep scope (the
  only entry point that sweeps every sink in one pass), the `--fix` boundary, and the closer.
- The plateau verdict table, the three-reason map and the classification bands lived in full in BOTH
  `compute-anchor-density § Steps 6-7` and `ai-patterns/setup-quality-scoring.md`, plus once more in
  each of their fallbacks — four copies of one contract. The skill keeps the arithmetic; the pattern
  keeps the explanation the arithmetic cannot carry.
- The 18-row per-adapter cheatsheet in `apply-pack-adaptation` **deleted** — and it was already
  stale, sending NEW-FILE commands to `.cursor/commands/<name>.md` after
  `tool-adapters/cursor/adapter.md` moved the primary surface to `.cursor/skills/<name>/SKILL.md`.
  The skill's five genuinely-own decisions stay. Also recorded: `_translate.md` and
  `_user-customization.md`, named as inputs, are `[PLANNED]` and ship for **zero** adapters — every
  reference to them was always running its fallback, which is now written as the behaviour.
- **NOT merged: the twelve skills.** Normalised for the house SKILL.md skeleton (14 headings shared
  by ≥20 of 115 files), measured redundancy is **2.1%** across 1,251 lines; highest pair
  `extract-flows-deeply ↔ extract-hotpaths` at 6.7% (n=4). Twelve distinct jobs.
- **NOT created: a rules file.** learning stays the only pack of 23 with none and the only ALWAYS-applied
  pack contributing **0** always-loaded tokens. Recorded as a deliberate decision in `_essentials.md`.

**Honesty fixes.** `pattern-emergence-watcher` claimed four triggers; two were false — the
`post-commit-learn.sh` hook only `echo`s a line into `ai/dynamic/.review-queue` (which
`session-start.sh` prints and a human drains), and there is no cron behind "Periodic: weekly scan".
Dispatched-vs-queued is now stated, matching `knowledge-curator`'s frontmatter and
`/learn-from-task § Dispatch`. `promote-decision`'s HALT gate grepped `ai/dynamic/_session-digest.md`
— 1 of 41 uses repo-wide, and not the path the baseline ships (`ai/_session-digest.md`); a gate
grepping a file that never exists passes because it finds nothing. `promote-pattern` Phase 6 gained
the grep-confirm / index / digest checks CHANGELOG 1.3.1 said its twin already had (it did not), and
`knowledge-curator § 8` gained the `/promote-pattern` digest trigger it was missing — without it the
digest still lists a just-promoted pattern under "Patterns currently emerging". `/eval`'s REGRESS
fired only on PASS→FAIL, so 7/8 → 2/8 was not a regression because both are FAIL; it now fires on a
score drop, which is the common shape since a case that never passes is the case nobody watches.
`knowledge-curator` duty 6 ("Detect orphans") was four bullets with no method — now four classes each
with a runnable procedure and an age qualifier, because an audit that re-reports every young artifact
is an audit people stop reading. `_essentials.md` said `extract-project-context` "is the single skill
in the pack"; the pack has twelve. `_topics.md` had no entry for `apply-pack-adaptation` — 562 lines,
the file that writes every anchor — so `validate-pack-consistency.sh` check 5 warned and it shipped
only by the copy loop.

Pack now: 3 agents · 12 skills · 8 commands · 1 ai-pattern · 0 `_examples/` fallbacks · 5,592 lines
(was 6,804: −1,632 from deleting `_examples/`, +420 of substantive content across 18 files, −1,212 net).
Still 0 rules, still absent from `scripts/_rule-budget-baseline.txt`, still 0 always-loaded tokens.

## 1.4.1 — 2026-08-22

**A property asserted of a check that opening the check disproves.** `skills/extract-codebase-overview/SKILL.md`
Step 7 read: "no cap is declared for this step, so Step 15 check 7 asserts `seen == present` here."
Check 7 asserts nothing of the kind. Its rules are: `seen`/`present` must be integers in
`## Coverage`; `seen < present` with **no** `[SAMPLED]` marker → FAIL; `seen == present` **with** a
`[SAMPLED]` marker → FAIL; generalizing claims in sampled sections must be `[inferred:]`;
`[CONTESTED]` arithmetic. Nothing is keyed to the uncapped row — a run that walks 12 of 40 controllers
and writes `[SAMPLED: 12/40 files]` on `## API surface` passes check 7 cleanly.

The 100% obligation is real, but it belongs to the Step 2.5 per-section denominator table
(*"none declared → must be 100%"*), not to check 7. Step 7 now says which one enforces what, and so
does the caller (`templates/phases/phase-2-profile.md`), where the same sentence had been repeated.

## 1.4.0 — 2026-08-20

- NEW `commands/recall.md`: retrieval over the memory this pack already writes. `/recall <query>`
  searches the project's existing `ai/` tree — the `ai/dynamic/` sinks, `ai/failures/_index.md`,
  ADRs, patterns, runbooks, directive bullets in `conventions.md`, and the `ai/audits/**`
  archives — and returns ranked POINTERS (`path:line`). Read-only. Flags `--kind` / `--owner` /
  `--since` / `--limit` (hard cap 25) / `--format=text|json|paths`.
- **No new store, and no new sink.** `templates/snippets/learning-sink.md` is unchanged, every
  promotion threshold is unchanged, and `/learn-from-task` and `knowledge-curator` are untouched.
  The gap this closes was never capture — it was that nothing could FIND what was captured.
  `ai/failures/_index.md` is an append-only don't-retry catalog whose entire value lands at the
  moment someone is about to retry the failed approach, and there was no recall path to it.
- NEW `scripts/gen-memory-catalog.py`: a second row producer for the existing BM25 engine, same
  9 columns and same module interface as `gen-pack-catalog.py`. Deliberately not indexed:
  `ai/dynamic/changelog.md` (a one-line activity log), the `.review-queue`, README/_template
  scaffolds, fenced format blocks, and any heading still carrying a `<placeholder>`.
- `scripts/pack-search.py`: one new argument, `--catalog=pack|memory`. The default path is
  unchanged — same tokenizer, same `k1`/`b`, same field weights, same synonyms, same hard cap,
  same footer — so the pack corpus keeps its row floors. Memory caches to
  `.claude/_memory-index.json` (gitignored, fingerprinted on size+mtime, never committed).
- NEW `templates/repo-baseline/.claude/hooks/recall-inject.sh` (UserPromptSubmit) — searches the
  same corpus with the user's prompt and injects the top 3 pointers as `additionalContext`, so
  the failure catalog surfaces itself before the failed approach is retried. **Opt-in**:
  inert until `touch .claude/.recall`. Context-only, always exits 0, never blocks, deduped per
  row per session, silent no-op without `jq` or `python3`.
- `update-session-log.sh` (Stop): additionally records the harness's `session_id` +
  `transcript_path` as POINTERS at the verbatim transcript the host already keeps. The transcript
  is never copied into the repo — a hook write is not an Edit, so `secret-scan.sh` never sees it.
  The first prompt (≤120 chars) is CONTENT and is recorded only under the `.recall` opt-in.
- Measured 2026-08-20 on three real consuming project corpora (106 / 246 / 294 rows): cold
  rebuild 17-45 ms, warm cache 2-4 ms, warm end-to-end 30-50 ms. No claim that recall improves
  outcomes — earning that means seeding `/eval` cases whose `guards:` cite memory rows and
  comparing `_scorecard.md` runs with the hook on and off. Until then: UNKNOWN.

## 1.3.2 — 2026-07-12

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

/eval SAFETY FIX — graded sub-agents are now dispatched READ-ONLY (propose answers as text, never
Write/Edit/Bash) so a scoring run can never mutate product source; observed 2026-07-12 a run leaked
brandService.ts + 5 other files. A stray write now voids the run instead of scoring a polluted repo.
Phase-6 continuous-learning pack — curator + drift/pattern watchers + now the measurement half.

## 1.3.1 — 2026-07-10

- promote-decision: added the Phase-6 Validate its twin promote-pattern already had — HALTs unless
  the numbered ADR exists with required sections + status:accepted + no placeholders, the pending
  entry is grep-confirmed removed, the index line is appended once, and the digest is regenerated.
  Was a mutating command with no verification.

## 1.3.0 — 2026-07-03

- NEW commands/eval.md: the measurement half of the learning loop. RUN/SEED/GUARD/REGRESS/RETIRE
  vocabulary; modes default | --case | --coverage | --seed; five detectors (unguarded, regress,
  stale, toothless, uncovered-failure); anti-theater Phase-6 that asserts a real _scorecard.md run
  block was written and that every FAIL produced a matching learnings.md sink entry.
- NEW baseline scaffold templates/repo-baseline/ai/evals/ — README.md (lifecycle + auto-vs-manual
  wiring note), cases/_template.md (scenario + answer key + guards: provenance), _scorecard.md
  (append-only run history), cases/.gitkeep.
- templates/snippets/learning-sink.md: documented /eval as a third writer of the
  ai/dynamic/learnings.md sink (failure hand-off), and _scorecard.md as its own recorded-outcome
  artifact (not a sink).
- _essentials.md + _topics.md: /eval added as an always-on core command alongside learn-from-task.

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

NEW /eval command + ai/evals/ baseline scaffold — the grade to /learn-from-task's capture. Replays
saved eval cases (scenario + answer key + guards: link) against the current knowledge base, scores
each, records an append-only _scorecard.md, and feeds FAIL/REGRESS back into ai/dynamic/learnings.md
— closing the loop that used to promote rules with no proof they worked. Five detectors (unguarded /
regress / stale / toothless / uncovered-failure) + coverage %. /eval is a third writer of the
learnings.md sink (snippet updated).

## 1.2.1 — 2026-06-22

- knowledge-curator.md: the inline 4-column learning-sink table (sink read → what you promote it to)
  extracted to templates/snippets/learning-sink.md and linked, so the canonical curator and the
  repo-baseline copy (which must stay body-identical) no longer carry a divergence-prone duplicate.
- learn-from-task.md: audit action-plan rollout carried into the version record.

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

curator learning-sink table extracted to templates/snippets/learning-sink.md.

## 1.2.0

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

provenance discipline + oracle approval stamp.

## 1.1.0

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

/promote-decision + /audit-knowledge.
