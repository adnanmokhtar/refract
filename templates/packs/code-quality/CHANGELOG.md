# code-quality pack — changelog

Release history for `templates/packs/code-quality/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

## 2.7.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 35,649 words before, 26,627 now.

- Rewritten: `STACK`, `_essentials`, `_topics`, `agents/dead-code-finder`, `agents/dependency-auditor`, `agents/error-detective`, `agents/legacy-modernizer`, `agents/monorepo-architect`, `agents/refactorer`, `ai-patterns/ai-assisted-change`, `ai-patterns/module-boundaries`, `commands/check-health`, `commands/find-module`, `commands/pre-commit`, `commands/quality-audit`, `commands/quality-fix`, `commands/refactor`, `commands/review-changes`, `commands/simplify`, `rules/engineering-principles`, `rules/quality-principles`, `skills/architectural-diagnosis`, `skills/architectural-diagnosis/references/graph-tools`, `skills/architectural-diagnosis/references/phase-0-artifact`, `skills/change-brief`, `skills/correctness-smell-scan`, `skills/correctness-smell-scan/references/dotnet`, `skills/correctness-smell-scan/references/go`, `skills/correctness-smell-scan/references/jvm`, `skills/correctness-smell-scan/references/php`, `skills/correctness-smell-scan/references/python`, `skills/correctness-smell-scan/references/ruby`, `skills/correctness-smell-scan/references/rust`, `skills/correctness-smell-scan/references/ts`, `skills/dead-code-scan`, `skills/dead-code-scan/references/dotnet`, `skills/dead-code-scan/references/go`, `skills/dead-code-scan/references/jvm`, `skills/dead-code-scan/references/php`, `skills/dead-code-scan/references/python`, `skills/dead-code-scan/references/ruby`, `skills/dead-code-scan/references/rust`, `skills/dead-code-scan/references/ts`, `skills/debt-ledger`, `skills/duplication-scan`, `skills/duplication-scan/references/clone-tools`, `skills/error-handling-scan`, `skills/error-handling-scan/references/dotnet`, `skills/error-handling-scan/references/go`, `skills/error-handling-scan/references/jvm`, `skills/error-handling-scan/references/php`, `skills/error-handling-scan/references/python`, `skills/error-handling-scan/references/ruby`, `skills/error-handling-scan/references/rust`, `skills/error-handling-scan/references/ts`, `skills/refactoring-sweep`, `skills/smoke-verify`, `skills/suppression-scan`, `skills/suppression-scan/references/dotnet`, `skills/suppression-scan/references/go`, `skills/suppression-scan/references/jvm`, `skills/suppression-scan/references/php`, `skills/suppression-scan/references/python`, `skills/suppression-scan/references/ruby`, `skills/suppression-scan/references/rust`, `skills/suppression-scan/references/ts`, `skills/test-shield`, `skills/type-safety-scan`, `skills/type-safety-scan/references/dotnet`, `skills/type-safety-scan/references/go`, `skills/type-safety-scan/references/jvm`, `skills/type-safety-scan/references/php`, `skills/type-safety-scan/references/python`, `skills/type-safety-scan/references/ruby`, `skills/type-safety-scan/references/rust`, `skills/type-safety-scan/references/ts`.
- Removed, their content is on the page that already said it: `_examples/quality-principles`, `_examples/review-changes`.

## 2.6.4 — 2026-12-28

- Changed: `agents/code-reviewer` reports a place changed though the task is not its business, as it reports a missed one.

## 2.6.3 — 2026-12-28

- Changed: `skills/architectural-diagnosis` sends a drawing of the graph to `@doc-writer`.

## 2.6.2 — 2026-12-27

- Changed: `commands/review-changes` takes its readers from `card-file.py team` instead of a table of its own.
- Changed: `agents/code-reviewer` clears a row only by quoting the line that stops it; a check one statement earlier stops nothing done between the two.

## 2.6.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/error-detective`, `commands/check-health`, `commands/pre-commit`, `commands/quality-audit`, `commands/refactor`, `skills/architectural-diagnosis/references/phase-0-artifact`, `skills/dead-code-scan/scripts/dead-code-scan.sh`, `skills/dead-code-scan/scripts/dead-names.py`, `skills/debt-ledger/scripts/debt-ledger.sh`.

## 2.6.0 — 2026-12-23

Measured runs of the pack read far more than a plain review and found no more. They also passed over faults that look like style: a file nothing imports, a flag with one possible value, a suppression with no rule over a whole file, a check that can never run.

- **`/quality-audit` works in three passes:** read every file freely and note everything wrong, run all seven searches and answer every line they print, then ask each class on the page for what was missed. One hit does not finish a class. One reader up to about 60 files or 6,000 lines; above that the files, not the classes, are split among at most four helpers. Every confirmed finding has its own line. "Unused" needs a search for globs, framework folders, config and scripts first.
- **The seven detector pages keep every class and `§` number.** Their searches moved unchanged to `scripts/<skill>.sh`, their stack tables to `references/<stack>.md`. New searches: names no other file mentions, files nothing names, flags with one value in every settings file (`dead-code-scan`), date-only strings and times compared for equality (`correctness-smell-scan`).
- **`suppression-scan/scripts/fix-diff-check.sh`** holds the check `/quality-fix` runs on its own diff; **`debt-ledger/scripts/debt-ledger.sh`** holds that skill's searches.
- **Six agents, six commands, five skills, both patterns and `STACK.md`** are shorter, with the same stops, contracts, verbs and outputs. `debt-ledger` matches items by text, so a moved line is no longer "paid" and "new". `test-shield` breaks the branch by one line to prove a pin works.
- **`_examples/`:** eleven abridged copies are gone; `_topics.md` falls back to the sources.

## 2.5.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.
- **askPolicy, review round 2.** find-module searches the synonyms itself before a "not found" verdict instead of asking.

## 2.4.1 — 2026-12-21

- **`/refactor` under `/task`:** the pack overlay cites [`card-run-record.md`](../../snippets/card-run-record.md) like `/fix-bug` and `/enhance-ui` do, so a card routed to this copy writes its run record. Without it `/task` stopped every refactor card as a stale install, and a refresh installed a copy that still failed.

## 2.4.0 — 2026-12-20

- **Reviewers end with their findings object under a run record:** `@code-reviewer`: each one's own `## Output` now says that a brief naming a `run_id` (a `/task` card) is answered with one `refract/findings/v1` object last in the final message (lens `code`), and the `_examples/` fallback carries the same clause. A brief that forgot to ask for it used to get markdown, which `persist-review.sh` ignored in silence and the card's check then refused as "no stamp"; now the hook records "returned no findings object — dispatch it again".
- **`/review-changes`, review round 4:** findings are named `F<round>.<n>` by the stamp's round.
- **`/review-changes`, review round 3:** the dispatching command copies each reviewer's stamped output unchanged.
- **`/review-changes`:** "NOT: to gate trivial changes" and "Trivial diffs → skip" contradicted the card rule that every card is reviewed. They now apply to a diff run by hand; under `/task` the one review rule (`templates/snippets/card-run-record.md` § 5) decides who reviews, at every tier, and this command lists its findings as `review.md` lines for the dispatching command to record. It still writes nothing.

## 2.3.2 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.
- **`@code-reviewer` routes a new package to `@security-auditor`'s dependency review (ARCH-9)**, as `@dependency-auditor`'s description says; `@dependency-auditor` is the whole-repo pass.
- **`engineering-principles.md` § Feature development states "one source per business fact"**, the rule ARCH-12 cites.
- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.3.1 — 2026-12-10

- **`/simplify`:** applies every candidate that passes the Phase 6 gate and lists them, instead of asking which.
- **`/pre-commit`:** before a push, the test level's `stage2` (or `ready`), not the full suite.
- **`/review-changes`:** with `.claude/testing.json`, its `stage2`, not the full suite; pattern files are read when present, and an absent one is named; a repeated tenant blocker goes to the project's own tenant rule.
- **`/check-health`:** with `.claude/testing.json`, its `full` command (typing `/check-health` is the person's word for the whole run).
- **`/quality-fix`:** the user's changes are committed first, never stashed.
- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.3.0 — 2026-12-10

A review of the diff alone sees what is there and cannot see what is missing. A card shipped with its image door missing a step; the skip was written in the PR body and no reviewer read the spec.

- **`@code-reviewer`:** Diagnose questions 5 (every place the thing inherits, study-before-build § 2b) and 6 (spec coverage, one row per requirement line, plus a grep of the PR body and notes for admitted skips); a `Spec coverage` block and a `Real flow` line in the output. It now reads the diff and the spec it serves.
- **`/review-changes`:** a completeness check — an open or `not built` line, a spec line with no list line, or a "not done" left in a PR body or notes file is a blocker.
- **`@dead-code-finder`:** flags every `TODO` / `FIXME` / `XXX` in production source, dated or not.

## 2.2.1 — 2026-11-30

A performance review of a real project found the same defects in many places, and its owner wrote rules so every task would get them right from the start. Nothing checked those rules after a task: `@code-reviewer` did not read the cheatsheet they were written in, and `@performance-optimizer` never ran on a small task.

- **`@code-reviewer`** reads `ai/_convention-cheatsheet.md`, so a rule the project added there by hand is checked on every diff like any other convention.

## 2.2.0 — 2026-11-26

**`/check-health` keeps the audits fresh.** The weekly pulse read the quality and test audit
reports and nothing else, and nothing ran it weekly. It now reads three more reports:
- `/audit-business` (business pack), the only row for status edges, money and stock balance, and
  inverses;
- `/security-audit` (security pack);
- `/perf-audit` (performance pack).

A missing report, or one older than 30 days, is AMBER and names the audit to run. A new
§ *Run it every week* gives the two ways to schedule it (`/schedule` or `/loop 7d`). It also
points to `/task add` to file the report's items as cards.

## 2.1.1 — 2026-10-18

- `/quality-audit` gains a ledger row: naming (M17) → align `naming-layout-scan` §1–§2 (N/A without align); convention-rule suppressions go to align `convention-ratchet-scan` §1. `error-handling-scan` no longer expects align to dispatch it.

## 2.1.0 — 2026-10-15

**Graph fixes and detector fixes from a read-only audit of a real NestJS + React monorepo.**

- **Integrator #44 closed.** `scripts/rank-source-files.py` read aliases from the root `tsconfig.json` only; a monorepo with per-app configs got "0 alias rules" and 21,101 unresolved specifiers. Every tsconfig/jsconfig now governs its own directory (`extends` followed, child `paths` replace the parent's, `tsconfig.base.json` fallback), workspace members resolve through `exports`/`main`/`types` mapped back to `src`, and unresolved specifiers split into external/asset/local: 8,543 unresolved (8,221 external, 204 assets, 118 local), 1→2,007 edges into `packages/`. Edges are labelled value/type/dynamic. Self-test 52/52.
- **`architectural-diagnosis` is read-only.** Its pre-flight ran `build-graph.py --corpus=project`, which wrote `<repo>/.claude/_graph.json`; `build-graph.py` has `--no-cache`/`--cache-dir` (self-test 14/14) and the pre-flight passes `--no-cache`. The fallback lane searches value edges only (0 runtime cycles, 28 type-only SCCs on that repo); `--ts-wrapper` prints a scratch tsconfig with absolute `baseUrl`/`paths` for dependency-cruiser on a read-only checkout; §9 prints `blocked (history …)` on a re-rooted or shallow history and falls back to the committed complexity baseline; step-8 retry grep 8→9; assets dropped from the graph.
- **`duplication-scan` ships an offline clone finder** (`scripts/clones.py`, jscpd report shape, `--self-test`); step 1b prints `history-blind k/n` and `WIDE?` rows; step 2 stop-list (16→10 names) and new 2b api/web same-stem pairs (24).
- error-handling 6a cause-as-first-argument (7→6), 4a memoisers (5→0), 4d framework-owned `void` and query-cache calls (364→136); correctness 4e test-data (21→10); type-safety 1a 60→56; suppression 0b split production/scripts/test, 3d′ unreached interface folders, 3e `ignores` that drop shipped code; dead-code grep 1 gates `pages/`/`app/` on a file router, `TEST-ONLY` rows, new 1b resolver lane, grep 4 `env.X` flags, 5b commented keys; `/quality-audit` Q5 excludes tests and a new production-bar line (no type-aware lint AND no `unhandledRejection` handler).
- Precedents `code-quality.md` § 88–92.

## 2.0.5 — 2026-10-14

**`type-safety-scan` Boundaries name the event-contract split.** A broker message parsed and cast with no runtime check (`JSON.parse(msg.value) as OrderEvent`) is §1 here. Distributed-systems `event-contract-scan` §2 routes those casts to this skill, and owns the contract half when installed: a breaking schema change (§1), and a schema'd topic read without its deserializer (§2). One site, two classes, deduped by `file:line`; `governance/ownership.json` row `event-contract` records it.

## 2.0.4 — 2026-10-10

**`/review-changes` reviews Kubernetes diffs with the detectors.** The `k8s` row dispatched `@k8s-reviewer` alone; it now runs `k8s-render-scan` first, then `k8s-availability-scan`, `k8s-wiring-scan` and `k8s-api-version-scan` over that render (infrastructure pack, when installed), with `@k8s-reviewer` judging their rows in refute mode — the shape the `ci` and `iac` rows use. Without the pack the axis is `UNREVIEWED(k8s)`. The `_examples/` twin carries the same row.

## 2.0.3 — 2026-10-10

**`/review-changes` reviews CI and IaC diffs with the detectors.** The `ci` row dispatches `pipeline-integrity-scan` (devops), `ci-security-scan` (security) and `suite-execution-scan` (testing), each when installed, with `@ci-reviewer` as the judge and `@deployment-engineer` grading the release, deploy, image and compose rows it hands over; a new `iac` row dispatches `iac-state-scan` and `iac-lifecycle-scan` under `@infra-reviewer`. Without the owner pack the axis is `UNREVIEWED(<axis>)`. The `_examples/` twin carries the same rows.

## 2.0.2 — 2026-10-10

**`error-handling-scan` § Boundaries handed log questions to an agent that no longer detects.** It
routed "log levels, log shape and missing metrics" to `@observability-reviewer`, which observability
2.0.0 rebuilt as a judge (`writes: none`). The rows now go to the detectors that own them, when the
observability pack is installed: a degrade path with no signal at warn or above → `log-signal-scan` §1
(LG-01), an error logged without its stack or type → §2 (LG-02), level misuse and log shape → §3–§4,
missing metrics → `metric-hygiene-scan`. Without the pack the line is listed tagged
`observability-class (owner pack not installed)`. A log line that replaces propagation stays §1 here.
§ Related names both skills.

## 2.0.1 — 2026-10-10

**`correctness-smell-scan` § Related named one of the three frontend owners its Boundaries route to.**
Boundaries send client cache staleness to `client-data-scan` §4, UI request races to
`client-data-scan` §3 and route-param races to `routing-scan` §8; Related listed only
`@data-flow-auditor`. It now lists `client-data-scan` (§3, §4, judged by `@data-flow-auditor`) and
`routing-scan` (§8), when the frontend pack is installed.

## 2.0.0 — 2026-10-05

**The pack reviewed, refactored and gated; nothing in it detected a correctness defect.** It had no
audit and no fix command. Swallowed errors, unobserved async failures, casts that lie at a
boundary, float money, naive time, suppressed rules and divergent copies were checklist lines in
`@code-reviewer`, three greps in the align pack, one paragraph in `/audit`, and a rule bullet
(`quality-principles`: "no `any` at boundaries", "a suppression needs justification") that no
detector enforced. `architectural-diagnosis` had the best class list in the pack and no executor:
"walk every file, extract imports", with fixed cut-offs (in-degree ≥ 30, ≥ 500 LOC) that flagged
458 files on a real monorepo, mostly its shared kernel and composition roots.

- **Six detector skills**, each a runnable pre-flight script with per-stack analyzer lanes,
  BAD/GOOD and "read the code" questions per class, a 3,000-hit path and a class coverage block,
  measured on a real NestJS + React monorepo (read-only) and on `benchmarks/fixtures/*`:
  `error-handling-scan` (§1–§7; the executor behind `concerns/error-handling.md` C4, proved by port
  fault injection), `type-safety-scan` (§1–§4), `correctness-smell-scan` (§1–§7, analyzer lane
  first), `suppression-scan` (§1–§3, proved by an unsuppressed re-run), `dead-code-scan` (§1–§5;
  replaces `dead-branch-scan`, deleted with its 18 references repointed) and `duplication-scan`
  (§1–§3, proved by a divergence test or a new-clones-only run against the merge-base).
- **`architectural-diagnosis` rewritten**, name kept: import-graph lanes per stack
  (dependency-cruiser, import-linter, ArchUnit, packwerk, deptrac, the Refract graph as fallback),
  cut-offs at the repo's own percentiles (`THR-ARCH-RELATIVE` in `governance/thresholds.json`), §9
  churn × complexity hotspots, and a nine-class coverage block. The Phase-0 evidence blocks
  `validate-optimize-artifacts.sh` reads are unchanged.
- **`/quality-audit`** (read-only): every detector on a whole repo, by signal on a diff; analyzer
  output parsed to rows, never pasted into a prompt; each BLOCKER and HIGH refuted by a verifier that
  did not find it; a fixed class ledger (error handling 7 · type safety 4 · correctness smells 7 ·
  suppressions 3 · dead code 5 · duplication 3 · architecture 9 · analyzer lanes · tests) and a
  `GO` / `GO-UNVERIFIED` / `NO-GO` verdict. **`/quality-fix`** closes its findings in two lanes:
  correctness failing-first with a concrete input, maintainability behaviour-preserving under a
  metric ratchet, its own diff self-checked with `test-integrity.py` and `oracle-check.py`.
- **One owner per class.** `/review-changes` and `/pre-commit` dispatch the detectors by signal on
  the changed lines; `/check-health` reads the newest `/quality-audit` report instead of
  re-deriving it. `@code-reviewer`'s Correctness, Security and Performance lines name their owner
  (`n-plus-one-scan`, `query-shape-scan`, `injection-scan`, `@tenant-isolation-reviewer`, …) and
  cite its row when it ran (D-13). `@dead-code-finder` no longer recommends `ts-prune` (last release
  0.10.3, 2022): it reads `dead-code-scan`'s Investigate bucket (D-8). `@error-detective` no longer
  greps source for swallowed errors inside a telemetry-only agent; it hands the code side to
  `error-handling-scan` (D-10). `debt-ledger` consumes `suppression-scan`'s inventory (grep 0b) and
  rule-id table (grep 2a) instead of a second, unexcluded grep.
- **Behaviour-changing classes are not shielded.** `test-shield` pins today's behaviour "bugs
  included", so pinning a swallowed error pinned the defect; it now skips the behaviour-changing
  classes, which go to `/quality-fix` failing-first (D-6). Outside the pack, the align pack's
  `silent-catch` moved from structural to functional, and `detect-drift` Detectors 1, 2, 4, 8 and 11
  dispatch `dead-code-scan`, `duplication-scan`, `error-handling-scan` and §9 hotspots; `/audit`'s
  Unhandled-I/O pass and code-quality axis, and `/optimize` Phase 2, dispatch these detectors.
- **`quality-principles` settles its four open precedence sides** (A1 Boy Scout bounded to touched
  lines, A5 the 30-line literal → `THR-FN-LEN`, A28 → `THR-DRY`, A30 validate at every trust
  boundary), names an executor per class, and states a length or complexity score as a triage
  cut-off, never a finding (D-7). It ships a `paths:` block at source (code and config files);
  `engineering-principles` stays always-on (it governs where code goes before the file exists).
  `scripts/test-rule-loading.sh` § 5 now asserts this pack too.
- **`STACK.md`** carries an analyzer lane table across eight stacks and the WARN trap (D-16).
- **All seven agents carry a `## Contract` block**; `scripts/lint-agent-contract.sh` now requires it
  for this pack.
- **Precedents** `precedents/code-quality.md` § 84–87 (elapsed durations, minor units shown with a
  divisor, a shared kernel's fan-in, type-only and thunk-only cycles).
- **Minimal install** adds `/quality-audit`; `/quality-fix` and five detectors ship in standard, and
  a minimal run prints their ledger rows `not run`, so it reads as unchecked, never as clean.

## 1.8.2 — 2026-10-02

**A missing reviewer no longer turns into the sweep reviewing itself.** `/review-changes`
(and its `_examples/` fallback) and `/check-health` answered an uninstalled reviewer with "perform
that review inline" / "perform that axis inline", noted as `inline:<reviewer-name>` — the agent
running the sweep graded the axis itself, and a health check could still score it GREEN. Now the
axis is reported `UNREVIEWED(<axis>)`, the sweep or health check is **INCOMPLETE** on it, and the
install that closes it is named. `scripts/lint-self-review.sh` fails the build if the old phrasing
returns. (`/pre-commit`'s `inline:<skill-name>` is unchanged: a mechanical check the skill would
also run, not a dispatched review.)

## 1.8.1 — 2026-08-23

**`_examples/simplify.md` shipped the procedure and dropped the gate that decides it worked.**
`commands/simplify.md:82` is `## Phase 6 — Validate (the production-grade gate, per applied
candidate)` — two arms (the flagging detector's fingerprint cleared at the site *and* net-lines ≤ 0;
the touched path covered by a test green before **and** after), with any candidate failing an arm
reverted into the run's `INCOMPLETE` / `UNVERIFIED` list. `:114` then mandates a **Verification
footer** as the checkable artifact of that gate, and claims `Simplified` only for candidates that
cleared both arms. The fallback's Phase 6 was three generic bullets titled plainly `## Phase 6 —
Validate`, with no Arm 1 / Arm 2, no revert-to-INCOMPLETE close, and no Verification footer at all —
its Output ended at `Apply [1,2,3] / [1,3] / none?`. On a no-signal project that fallback IS the
artifact, so every such project got a `/simplify` that could report green-and-fewer-lines as
success. Phase 6 now carries both arms and the revert rule, and the Output carries the Verification
footer with an explicit `Verdict: SIMPLIFIED | INCOMPLETE`.

Found by widening check 8b's `CLOSING-SIGNAL-LOSS` vocabulary: `GATEH` listed `production-grade
verdict` but not `production-grade gate`, so this pair was never evaluated. It was the only live
instance the widening surfaced across all 282 pairs.

## 1.8.0 — 2026-08-22

- **Audit corrections (same release).** Four boundary sections asserted repo-wide uniqueness without
  checking the repo — the batch's own "asserts a measurement it never took" failure, transposed onto
  routing claims. `/simplify` claimed its `net-lines ≤ 0` + no-new-symbol gate pair was unique;
  `/align-gate` runs both as checks 3 and 4 of its 14-check matrix, so the claim is replaced with a
  table separating the two by *what the gate is attached to*. `/review-changes` claimed "nothing else
  in the repo" returns a merge verdict on a diff — its own sibling `/pre-commit` and `database`'s
  `/migration-review` both do; it now routes by input. `/check-health` claimed to be the pack's only
  diff-free command; `/find-module` is diff-free too. Separately, `/refactor` told developers to
  extract a shared helper at **≥2** call sites while the agent it dispatches refuses that number
  outright ("Not 2 — premature abstraction is worse than duplication", `refactorer.md`); all three
  occurrences now read ≥3 and cite the agent. `docs/CHEATSHEET.md` was stale in five rows that never
  matched their sources — regenerated with `scripts/gen-cheatsheet.py`.

- **ai-patterns/ +2 (the pack had none).** `module-boundaries` and `ai-assisted-change` carry the
  placement judgement, layer detail, enforcement wiring and AI-change reasoning that
  `engineering-principles.md` was holding in every session's context. Always-loaded rule cost
  4441 → ~3628 tokens; the rules keep the invariants, the patterns carry the depth. The four
  pointers into them were written pack-relative (`ai-patterns/<x>.md`) and are now written in the
  form the installer actually produces (`ai/patterns/<x>.md`) — `phase-4.2-apply.md` copies
  `ai-patterns/` into `ai/patterns/` while rules land in `.claude/rules/`, so the pack-relative
  form resolved to `.claude/rules/ai-patterns/`, which no install has. The pointer IS the shrink
  strategy here, so a dangling one costs the whole lift.
- **All 7 agents: `## Related` replaced by a real boundary.** Each states the axis it reads (diff /
  one symbol / tree reachability / manifest / telemetry / shape gap / workspace graph) and hands
  the rest over by name. Previously every agent listed its six siblings with the text "sibling
  agent in code-quality pack", which told a reader nothing about what was NOT its job. Present in
  the `_examples/` fallbacks too — all 7 dropped the section entirely before this.
- **dependency-auditor: fabricated data removed, evidence contract added.** Deleted a CVE
  attributed to the wrong package with the wrong weakness class, a gzip size understated ~3x, and
  a worked example that listed one package as unused, as bundle-resident and as an upgrade target
  at once. Replaced with a per-dimension evidence contract, three self-consistency checks, and a
  placeholder-only output template. Scope narrowed: it consumes `deps-audit` / `@security-auditor`
  / `debt-ledger` rather than re-deriving them, and owns the cross-dimension synthesis alone.
- **code-reviewer: diagnosis before checklist.** New `## Diagnose the change` step (what does it do,
  which file carries it, is it the right shape, blast radius), design-first review order, the
  every-line obligation and cited what-was-done-well — all sourced to Google eng-practices. New
  three-state Verification block: a verdict may no longer be conditional on "tests green" unless a
  run in that session produced it; `UNVERIFIED` is the honest default for a diff-only review.
- **refactorer: the new-symbol boundary resolved.** "Auto-halt on new symbols" contradicted three
  of the ten closure verbs, which create symbols by construction. Restated as extraction (can you
  point at the lines it is made of → proceed) vs introduction (a concept the codebase lacks →
  halt), and `flatten-conditional` vs replace-with-polymorphism split explicitly. Its fallback
  regained the whole two-arm done-gate, which it had been shipping without.
- **legacy-modernizer: dead recipe deleted.** The Python 2 → 3 section recommended `2to3` and
  `futurize`; both were removed from the standard library in Python 3.13. Per-framework recipes
  replaced by the three shapes that generalise (side-by-side router / migrate-on-touch /
  dual-implementation). Trigger moved off `codebase_age_above_2y` — in 2026 that fires on almost
  every repo. "Coverage > 70% before migrating" replaced by per-branch pinning.
- **error-detective: no telemetry, no report.** Mechanical halt when no log sink or tracker can be
  queried, instead of inferring an incident from `catch` blocks. "Pareto: top 3 → 80%" and the
  fixed 50-occurrence floor replaced by cuts computed from the window under review.
- **monorepo-architect: measurements are measured.** Tool-comparison table dropped (stack-specific
  and reproducible on demand); CI-time, cache-hit-rate and speedup figures now print
  `MEASUREMENT UNAVAILABLE` rather than an estimate; `>=3 apps OR >=5 libs` and "remote cache at
  >=3 engineers" replaced by the ratios that actually decide them.
- **dead-code-finder:** the 90-day flag rule and 3-month comment rule replaced by determinants
  (can the other branch still be reached; has the block survived a release boundary untouched).
- **quality-principles:** `## Review checklist` deleted — all seven boxes restated Must/Must-not
  bullets 30 lines above them. Pagination / parameterized-queries / index-on-every-FK dropped to
  their owning packs; this file's flat "index every FK" was wrong on InnoDB, which creates it.
- **STACK.md:** `pre-commit` is a command, not a skill; the stack-conditional hook no longer points
  at `_v2-anchors.md`, a migration-pack artifact absent from a code-quality-only install.
- **find-module: the last invented weight, and the fallback that still shipped all four.** The
  rewrite that replaced the `Score: 100 / 80 / 70 / 30` block with a ranked ORDER — because "a
  fabricated weight is exactly what this command's own `cite-or-halt` verb exists to forbid" —
  stopped one line short and left `- String reference only = 30.` sitting inside the paragraph
  that retracts it. `_examples/find-module.md` was never re-cut at all, so the greenfield install,
  where the fallback IS the command, shipped the complete retracted table. Both fixed; the
  fallback also gained the `### The boundary this command owns` + anti-triggers section the source
  had grown, and its worked output stopped prescribing a NestJS/Prisma tree (`src/modules/…`,
  `prisma/migrations/…`, `.spec.ts`) to every project that installs it.
- **Four command fallbacks carried the pre-routing `description:`.** check-health, pre-commit,
  review-changes and simplify had source ≡ fallback descriptions before this release; the batch
  rewrote the source descriptions to add explicit anti-triggers for `/do` routing, edited the
  fallback bodies, and left the fallback frontmatter alone. Greenfield installs the fallback
  verbatim and routes on its `description:`, so the routing fix reached no greenfield project.
  All four now match their source.
- **simplify shipped two incompatible closed vocabularies.** The frontmatter claimed `dedupe /
  inline / remove-dead / collapse-abstraction`; the body listed `remove / inline / dedupe /
  rename-comment-out` and closed with "That's the entire vocabulary." For a command whose entire
  contract is a CLOSED verb set that is fatal — the router matches one, the executing agent obeys
  the other. The body's set wins: it is also the repo's canonical structural set
  (`align-discipline.md § Closure verb outside vocabulary`), while `remove-dead` and
  `collapse-abstraction` appear in no other file in the repo.
- **`_examples/refactor.md` deleted.** A 20-line usage anecdote with no frontmatter, pinned to a
  TypeScript path, which the `refactor` topic already disowned in favour of the
  `commands/refactor.md` overlay — while that entry's own comment asserted "no `_examples/`
  abridgement ships, deliberately, so there is nothing to drift from it." The file shipped. Any
  glob-based fallback resolution installed the anecdote over the overlay, which is the hazard
  `phase-4.2-apply.md § 4.2-AUTHOR` names by hand. frontend and mobile deleted theirs for the same
  reason; this was the third.
- **quality-principles: two numbers that were never measured, and one contradiction.** The
  Enforcement section says to set the duplication gate "from your own baseline, not a published
  number" — while the Hard rule three sections above imposed a flat 30-line function cap on every
  project regardless of what its linter is already configured to enforce. The cap now reads the
  project's configured max first and falls back to 30 only where nothing is configured, matching
  how `align-discipline.md` has always phrased it ("function > project's max-lines threshold").
  Separately, "Speculative abstractions — wait for the **second** concrete use" sat nine lines
  above "extract on the **third** occurrence, not the second (premature)"; the two bullets are now
  one and defer to the rule of three. `## Should`'s file-ordering bullet is gone — it prescribed an
  order and then said to ignore it if the codebase differs, which is the Consistency rule already.
- **engineering-principles: the fork test is not a percentage.** "Existing code covers ~90% of the
  need → refactor it; ~50% → that's a real fork" put two unmeasurable numbers where a judgement
  belongs — you cannot compute what fraction of a need existing code covers, and the Hard rule
  repeated the 50% as if it were a gate. Replaced by the test that actually decides it: fork only
  when the two cases need *different invariants*, and if you cannot name the invariant you are
  duplicating. Also merged the `shared/`-bucket ADR bullet into the module-placement bullet it
  restated, folded the third `module-boundaries` pointer into the Enforcement bullet, and dropped
  the Phase 4.6 parenthetical that the preamble already states.

## 1.7.0 — 2026-07-10

- refactorer: two non-negotiable invariants — measurable-improvement / no churn-for-churn, and
  behavior-preservation PROVEN on the touched surface (green characterization/tests).
- simplify: mechanical halt deepened into a production-grade gate carrying both arms in the
  four-verb vocabulary.

## 1.6.1 — 2026-07-10

- engineering-principles: dropped the dangling scripts/audit-shared-utils.sh TODO (the script never
  existed); shared/utils-growth-needs-ADR is now honestly enforced by the reviewer-rejection gate,
  stated as review-not-script.

## 1.6.0 — 2026-07-10

- skills +1: debt-ledger (persisted ranked tech-debt ledger — dated TODOs, unjustified suppressions,
  deprecated-API use, version-lag — diffed run-over-run; the longitudinal tracker check-health
  cites).

## 1.5.1 — 2026-06-26

- refactorer agent: added a reciprocal boundary route — an algorithmic change (swapping the
  algorithm/data structure for a different complexity class) is not
  behavior-AND-complexity-preserving, so it routes to the new algorithms pack (`/analyze-complexity`
  / `/design-algorithm`), alongside the existing `/optimize` route. Makes the algorithms pack's
  claimed hand-off real (rendered-not-asserted).

## 1.5.0 — 2026-06-16

- review-changes: NEW dependency-manifest category + reviewer — a diff that ADDS a package
  (package.json / lockfiles / go.mod / requirements.txt / Cargo / pom / gradle / Podfile) triggers a
  dependency review (maintenance / license / size / CVE / already-present-primitive); version bumps
  ignored. Closes the suite-wide dependency gate at the final PR gate.
- review-changes: NEW universal secret-scan — runs on EVERY changed file, not just auth-category
  (security-auditor previously only fired on auth files); a committed credential is a BLOCK
  regardless of file category. Inline fallback (entropy + known key prefixes) when the skill isn't
  installed.
- review-changes: NEW universal coverage-gap check — added business logic with no covering test is
  flagged even when no test file was touched (test-reviewer otherwise never dispatches); blocker on
  security / data-integrity / write-path changes.
- review-changes: NEW missing-agent inline fallback (parity with add-feature / fix-bug) — an
  uninstalled reviewer is performed inline against its checklist (inline:<reviewer-name>), never
  silently skipped. Added matching invariants + rules.
- _examples/review-changes.md synced on the four new dimensions (pre-existing drift — missing '##
  The Premise' section + change-brief universal reviewer — left as-is; flagged for a separate
  regeneration).

## 1.4.2 — 2026-06-14

- architectural-diagnosis + refactoring-sweep skills: added the `name:` frontmatter field (was
  missing; the 3 migration skills already had it) — makes Cursor/Codex SKILL.md translation
  mechanical instead of LLM-authored.
- architectural-diagnosis: fixed dangling reference to a non-existent 'step 4.7' in the
  migration-discipline cross-ref — now points at the detector pass (Procedure step 4).

## 1.4.1 — 2026-06-13

- refactorer agent: removed 3 verbs from the 'Safe refactors' table that fell outside
  refactoring-sweep's closed 10 AND tripped the agent's own new-symbol auto-halt — value-object
  introduction, conditional→polymorphism, reduce-fan-out; these now route to /optimize.
- refactoring-sweep skill: now names /refactor as its core apply-engine consumer (the 10 verbs ARE
  /refactor's closed vocabulary) — fixes the one-directional wiring where /refactor dispatched the
  skill but the skill never named it.

## 1.4.0 — 2026-06-06

- Adds change-brief skill — the comprehension gate. 'If you can't explain the code, it isn't yours'
  was advisory in engineering-principles § AI-assisted development; now mechanical: every
  non-trivial change carries a 5-field brief (What / Why this shape / Edge cases / Blast radius /
  Verified by) in the commit/PR body, generated (mode A) + validated (mode B: presence, hand-wave
  grep, citation check, echo check, verification check) by the skill.
- Wired into /pre-commit (new 'Comprehension gate' step in Phase 6 — missing/failing brief is a
  blocker) and /review-changes (universal dispatch alongside code-reviewer).
- Trigger tiers scale the gate with risk (>20-line diff, new dependency/public symbol/abstraction,
  I/O-auth-payments touch, error-path/default/permission-gate change); typo fixes, mechanical
  renames, formatting, lockfile-only changes are exempt — no manufactured ceremony.
- engineering-principles.md § AI-assisted development gains the operationalizing bullet;
  _essentials.md + _topics.md updated in the same change.

## 1.3.0 — 2026-05-30

- Adds test-shield (pre-sweep coverage gate) + smoke-verify (post-sweep stack-agnostic boot-check)
  skills, wired into /optimize (Phase 0.5 + final) and /audit (steps 5 + 7). Closes audit #9/#11:
  'tests stay green' only proves preservation when a test covers the touched branch, and a green
  suite doesn't prove the app boots.

## 1.2.0 — 2026-05-03

- Sync-chain repair: _essentials.md now lists engineering-principles alongside quality-principles.
  The rule was orphaned in _essentials despite being shipped as a peer governance rule.

## 1.1.0 — 2026-05-03

- Adds architectural-diagnosis + refactoring-sweep skills (back the new /optimize Phase 0 +
  refactoring class).

## 1.0.0 — 2026-04-26

- Initial code-quality pack release.
