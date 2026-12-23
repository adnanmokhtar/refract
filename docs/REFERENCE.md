# REFERENCE

The manual you read when something refuses, surprises, or fails. Companion to `README.md` (install + commands) and `docs/COMMANDS.md` (full flag list). This doc covers the *why*, the *halts*, and the *recovery* paths.

## When to read this doc

- A command refused with `REFUSED — N mandatory check(s) failed`.
- You see `<TBD>` markers in generated files and don't know if they're a bug or by design.
- The migration pack asked you a question you didn't expect, OR didn't ask one you did.
- An agent emitted `etc.` / `...` / `several` / `appears` and you want to know why the validator caught it.
- A heading in `_extracted-codebase.md` says `[SAMPLED: 10/412 files]`, or `--refine` keeps returning `PLATEAU-WEAK` on a score you thought was fine.
- `/delegate` refused with an exit code, or its `result.json` says `committed: false` and you cannot tell whether anything happened.
- A pack edit turned `validate-pack-consistency.sh` check 8b red.
- A hook refused: `card-record-gate` held a card's PR, the Stop gate blocked or said `NOT verified`, `persist-review` rejected a reviewer's output, or `/task` said `Stale install`.
- `/setup-project --refresh` left DEFER rows, listed conflicts or a `_proposed-settings-hooks.diff`, and you want to know what it kept and why.
- You moved to a new device and need the full restoration path.
- You want to understand the discipline patterns every command + agent + skill follows.

## Table of contents

- [The four discipline patterns](#the-four-discipline-patterns)
- [`<TBD>` lifecycle](#tbd-lifecycle)
- [`[SAMPLED]` — extraction read part of your repo](#sampled--extraction-read-part-of-your-repo-and-said-so)
- [Phase 5 audit failure modes](#phase-5-audit-failure-modes)
- [`/setup-project --refresh` — what it merges, and what it leaves for you](#setup-project---refresh--what-it-merges-and-what-it-leaves-for-you)
- [Migration end-to-end](#migration-end-to-end)
- [Align (declared-convention enforcement) end-to-end](#align-declared-convention-enforcement-end-to-end)
- [Universal commands (`/do`, `/task`, intent gates, gap-fill commands)](#universal-commands)
  - [When a run asks you — `askPolicy`](#when-a-run-asks-you--askpolicy)
- [`/delegate` — refusals, exit codes, and the empty diff that isn't](#delegate--refusals-exit-codes-and-the-empty-diff-that-isnt)
- [`/ui-sweep` — project-wide UI/UX specialist](#ui-sweep--project-wide-uiux-specialist)
- [`/ui-crawl` + `/ui-crawl-fix` — paired QA crawler + auto-fixer](#ui-crawl--ui-crawl-fix--paired-qa-crawler--auto-fixer-v12)
- [`/design-first` + `design-canvas` — design before code, on a canvas someone approves](#design-first--design-canvas--design-before-code-on-a-canvas-someone-approves-v127)
- [`/redesign` — from-scratch page rework with approval gate](#redesign--from-scratch-page-rework-with-approval-gate-v13)
- [`/art-direct` — invent the visual direction](#art-direct--invent-the-visual-direction-v15)
- [`/add-theme-variant` — add a new theme to a multi-theme app](#add-theme-variant--add-a-new-theme-to-a-multi-theme-app-v117)
- [`/clone-design` — clone an external design reference into static HTML/CSS](#clone-design--clone-an-external-design-reference-into-static-htmlcss-v118)
- [`/grab-site` — faithfully mirror a live website](#grab-site--faithfully-mirror-a-live-website-v119)
- [Memory system](#memory-system)
- [Validator scripts](#validator-scripts)
- [Guards that refuse — and how to read the refusal](#guards-that-refuse--and-how-to-read-the-refusal)
- [Common pitfalls](#common-pitfalls)
- [New device setup](#new-device-setup)

---

## The four discipline patterns

Every command, agent, skill, and ai-pattern in this repo follows the same shape. If you understand these four patterns, you understand why things halt, why questions are or aren't asked, and why ceremony scales with risk.

### 1. Premise (top of file)

The first thing the LLM reads in any command/agent/skill. A 4-6 line bolded statement that anchors the file's truth-source. Examples:

| File type | Premise truth-anchor |
|---|---|
| `find-and-fix.md` (migration) | **V1 is production. V1 wins.** |
| `add-feature.md` (any pack) | **Existing siblings are the truth. Match before innovating.** |
| `fix-bug.md` | **The bug is real. The fix is small. The pattern almost always exists elsewhere.** |
| `parity-auditor.md` | **V1 is production. Default closure is `code-edit` toward V1.** |
| Audit commands (a11y-audit, security-audit, etc.) | **Find real issues, no hand-waves. Cite `<path:line>`.** |
| Refresh commands (refresh-knowledge, doc-refresh) | **Source code is the truth. Refresh = re-derive, never invent.** |

The premise is **the first instruction the agent absorbs**, before phase descriptions or methodology. This is deliberate — we tested putting it later, agents balanced it against other rules and the discipline leaked.

### 2. Closure-verb table

Maps risk/complexity to ceremony level. Default is **trivial-tier** (just do it). Heavy ceremony is opt-in.

```
| Tier      | Trigger                                  | Required output     |
|-----------|------------------------------------------|---------------------|
| Trivial   | (default — no promoter triggers)         | Code edit only      |
| Standard  | 1-3 P1 gaps OR API contract divergence   | + 1-paragraph plan  |
| Heavy     | P0 / cross-repo / write-path / security  | Full ceremony       |
```

This is why `/find-and-fix F014` doesn't ask you 10 questions — most rows are trivial-tier and ship with one summary at the end. It's also why `/port-feature --heavy` is rare-by-design.

### 3. Mechanical halt

Every command has at least one halt rule **enforced by a validator script** (not just rule-text the agent must remember). Examples:

- `find-and-fix` — `gaps_in == gaps_closed` enforced by `check_gap_count_parity` in `validate-migration-artifacts.sh`.
- `migration-gate` — refuses PASS if any feature row in the phase has missing artifacts.
- `align-gate` — 17-check matrix carried by `validate-align-artifacts.sh` (gap-count parity, net-lines on structural ≤ 0, no new symbols the oracle does not name, oracle cited and unmodified, proof class + VC approval, owner rows routed, idiom citation) and `align-sweep-gate.py` (line-level scope, re-detect zero, one way per pattern, tests locked, emitted names, value round-trip, non-vacuous, ratchet shrink-only); a check that printed `NOT RUN` on rows it applies to refuses.
- All audit commands — hand-wave grep refuses outputs containing `etc.` / `...` / `N+ items` / `appears to` / `several places` / `multiple endpoints`.
- `add-feature` (delivery) — `risk-tier.py` picks the tier, T0–T3, before code and only ever promotes (`templates/governance/tiers.json`). T0 is a direct edit plus checks, with no run. From T1, the lane skill (`lane-backend` / `lane-frontend` / `lane-mobile`) runs a **prior-art gate** before design that searches by behavior for an already-shipped capability and HALTs on a near-duplicate (sibling-mirror copies a shape but never catches feature duplication); a **new-dependency gate** that halts any package/Pod/Gradle dep no sibling already uses for a dependency review (maintenance / license / size / supply-chain; mobile also checks forced native permissions) before it lands; and the sibling-shape halt, which refuses new files that diverge from sibling shape. The minimal observability sign-off and the diff-scoped security pre-flight are a floor at every tier the diff triggers them. T2 runs the full chain — requirements, design, a locked acceptance contract, parallel read-only reviews; T3 adds a threat model, holdouts, property-based and mutation tests, `release.md` and four human gates (H1–H4). A reviewer that is not installed is `UNREVIEWED(<axis>)` and the run is INCOMPLETE — never an inline self-review — and COMPLETE comes only from the verifier's `verdict.json`.
- `setup-project --refresh` (M35) — `run-preflight.sh` takes the Phase 0 backup deterministically; `audit-setup.sh` C2a refuses success without it, and C2k regenerates the study report post-apply and refuses success while any actionable row is neither APPLIED nor RECORDED in `.claude/_refresh-decisions.md` (`--reject` / `--keep-ours` / `--resolve` / `--keep` with rationale). Kept/resolved rows re-open automatically when the pack source changes (`pack@sha8` mismatch). **C2l** warns when a pack **command** was rejected on capability-overlap ("repo has" / "covered by" / "handled by" / "v1 has curated") yet leaves no native same-named command and no `→ use /<equivalent>` breadcrumb — so a user typing `/<cmd>` gets nothing (M35 rule 4; observed 2026-06-20 when `/enhance-ui` silently vanished from a consumer project). Out-of-scope rejections ("not applicable", "out of scope") are exempt. **C2s** (warn-only) flags a curated command **kept** over a richer pack counterpart (`KEEP-OURS`) that is shallower than the standard on either axis: **(1) missing safety gates** the pack carries (sampled set: prior-art / new-dependency / intent gate / `## What to do next` / sibling-shape / coverage-gap / secret-scan-method / change-brief / missing-agent fallback), **and/or (2) thin section structure** — missing ≥3 standard sections the pack has (Phase 2 Organize / Phase 5 Update / Phase 6 Validate / Phase 7 Improve / Failure modes / Output / Invariants) **while also < 55% of the pack's length** (the length gate spares a complete-but-flat command — e.g. a dense audit — from a false flag). The structure axis closes the hole gates alone missed: a kept command can carry every gate yet still be a 90-line stub lacking the decompose/validate/improve/failure-mode/output scaffold (observed 2026-06-21 — a consumer project's `add-feature` had all gates but was 89 lines vs the standard's 402). Preserving the bespoke command is correct; C2s names the missing gates **and** missing sections and recommends deepening to the standard's structure (keep its agents + anchor), so a shallow kept command is never discovered by accident. Bespoke commands with no pack counterpart are never flagged.

The pattern: **mechanical enforcement beats agent self-policing**. If the agent forgets the rule, the script catches it.

### 4. Lightweight default

The 7-phase ceremony (Understand → Organize → Retrieve → Generate → Update → Validate → Improve) is **opt-in for genuinely heavy work**. Most commands ship with explicit notes that trivial cases skip phases 5+7 (or 4.6+4.8) entirely.

`canonical-command-template.md` was flipped to make skipping the **default**, not the exception. Every command derived from it inherits this.

---

## `<TBD>` lifecycle

`<TBD>` markers in scaffold files are **deliberate placeholders**, not bugs. They appear in 2 specific files:

- `.claude/_codebase-scan.md` — sections 8-15 (module map, architecture pattern, conventions, drift findings, structural recommendations)
- `.claude/_refresh-extract.md` — sections 2-9 (ADRs preserved, validated corrections, project intent, custom rules, custom agents/skills/commands, implicit architecture, detected stack, and § 9 migration mapping when migration is in scope). `audit-setup.sh` C2b1 fails the run on any of §§ 2-8 left `<TBD>` (§ 9 only when migration is in scope); §§ 10-12 are recorded for Phase 4 to consume and are not shell-gated.

### The flow

```
Phase 0.0  (scripts — both files are SCAFFOLDED here, by script, not by the LLM)
  scripts/deep-codebase-scan.sh         →  writes _codebase-scan.md
                                           mechanical sections filled
                                           prose sections = <TBD>
  scripts/refresh-extract-checklist.sh  →  writes _refresh-extract.md
                                           § 1 auto-inventory filled
                                           §§ 2-9  = <TBD>  (8 gated prose sections)
                                           §§ 10-12 recorded, not shell-gated

Phase 0.2  (LLM)
  FILLS _refresh-extract.md §§ 2-9 in place.
  It does NOT create a second file — one artifact, one name
  (`templates/phases/phase-0-backup-extract.md § 0.2`,
   `templates/critical-execution-rules.md § Rule 6`).

Phase 4.6-DEEP / 4.7-DEEP / 4.8-DEEP  (LLM)
  Dispatches extraction skills:
    extract-architecture-deeply  →  fills "Architecture pattern"
    extract-conventions-emerging →  fills "Conventions visible"
    extract-base-class-idiom     →  fills "Patterns repeated 3+ times"
    extract-codebase-overview    →  fills "Module map"
    extract-failures-from-history →  fills "Architecture decisions implicit"
  
  All <TBD> become real, project-specific content.

Phase 5 audit
  scripts/audit-setup.sh  →  greps for any remaining <TBD>
  If found  →  REFUSED. The run is incomplete.
```

### What to do when you see `<TBD>`

1. If it's the freshly-generated state, **let `/setup-project` continue** — Phase 4.6/4.7/4.8 DEEP fills them.
2. If `/setup-project` already exited and they're still `<TBD>`, **the run was incomplete**. Common causes:
   - You used `--include=<pack>` — this scopes the run and may skip deep extraction. Re-run **without `--include`** to trigger full Phase 4 deep-fill.
   - You used `--minimal` — by design skips deep extraction.
   - The session was interrupted before Phase 4 finished.
3. If you re-run and they STILL don't fill, that's a real bug — the orchestrator isn't dispatching the extraction skills.

### Vue/React mustache syntax is NOT `<TBD>`

A grep for `{{...}}` will match Vue template interpolation in code examples. Those are real code, not placeholders. Only `<TBD>` (literal angle-brackets-T-B-D-angle-brackets) is the placeholder marker.

---

## `[SAMPLED]` — extraction read part of your repo, and said so

`[SAMPLED: <seen>/<present> <unit>]` on a heading inside `.claude/_extracted-codebase.md` means the section under it was built from a **sample**, and the ratio says how big a sample. Nothing is broken. But it changes what the rest of the run is allowed to claim, and it can stop `--refine` from ever declaring itself finished — which is the part that surprises people.

It is not a big-repo marker. Six steps of `extract-codebase-overview` cap or sample **at any repo size** (Steps 3, 4, 5, 6, 8, 12), and the damage is proportional to `present − seen`, not to `present`: a 900-file repo whose `## Conventions` rests on 10 files per category is nowhere near a monorepo and is exactly where the caps bite hardest (`templates/packs/learning/skills/extract-codebase-overview/SKILL.md § Failure modes`).

### The three things you will actually see

**1. A `## Coverage` section on every run — including at 100%.** Extraction prints, and persists:

```
Coverage:   <S>/<P> source files cited (<PP>%)  [census: <git-ls-files|find>@<short-sha>; <X> excluded: <named reasons>]
  <pkg-a>   <s>/<p> (<pp>%)
  <pkg-b>   <s>/<p> (<pp>%)  [SAMPLED: walk depth 4]
Sampled sections: <none | Conventions 10/412 files, Architecture 8/1204 files>
```

`Coverage: 412/412 (100%)` is a result, not silence. Coverage is reported unconditionally so that the *absence* of a `[SAMPLED]` marker carries information — a signal whose absence means either "we read everything" or "we sampled but you were under a threshold" is not a signal (`extract-codebase-overview/SKILL.md § Output format`, `§ Failure modes`). The denominator is computed in shell before any prose is written, via `git ls-files` (which inherits `.gitignore`, so vendored and built trees never enter the count); a repo without git falls back to `find` and records `census_method: find`, and a `find` denominator is only ever comparable to another `find` denominator.

**2. `[inferred: …; sampled 10/412 files]` where you expected `[found:]`.** A citation proves the file it points at; it never proves the population that file was drawn from. So a *generalizing* claim — "all entities carry a tenant column", "all repositories extend `BaseRepository`" — drawn from a sampled section may not be written as `[found:]` **even though the path resolves**. It is downgraded and carries the ratio (`extract-codebase-overview/SKILL.md § Mechanical halt`; `apply-pack-adaptation/SKILL.md`, the "If extraction has only PARTIAL signal" block under `#### NEW-FILE`). If a generated rule's `## Project-specific` block reads less confident than you expected, this is usually why, and it is deliberate: a true citation laundering an untrue generalization is the failure this marker exists to stop.

**3. `PLATEAU-WEAK (reason: coverage)` on a healthy-looking score.** See below.

### `[SAMPLED]` is not `[EXTRACTION-WEAK]` — they must not be read as degrees of the same thing

| | `[EXTRACTION-WEAK]` | `[SAMPLED]` |
|---|---|---|
| Means | **no** signal for this topic | **partial** signal — there is real content |
| Generator mode | routes the track to COPY (the pack `_examples/` fallback ships verbatim) | unchanged — the same generator authors, with qualified claims |
| Anchor length | thinned | **full length, not thinned** |
| Remedy | grow the signal, or accept the copied fallback | raise coverage, or accept the sample on the record |

Blurring them would collapse two working behaviours into one, at which point one of the two markers is redundant. They stay distinct: **no signal → different generator; partial signal → same generator, qualified claims.**

### `PLATEAU-WEAK (reason: coverage)` — plateaued at 81/100 and still exit 2

`/setup-project --refine` will not emit `PLATEAU-DEEP` while any `[SAMPLED]` marker survives in `_extracted-codebase.md`. The verdict becomes `PLATEAU-WEAK` with `reason: coverage`, and **the verdict outranks the score** — avg 81 still exits `2` (`templates/phases/phase-5.5-quality.md § Coverage precondition on PLATEAU-DEEP`, plus the **Exit codes** list that closes that file).

The reasoning: `signals_consumed = 92%` measures the fraction of the extracted *signals* that were consumed, not the fraction of the codebase they were extracted *from*. If `## Conventions` rested on 10 of 412 files, 92% of an 8% sample is not exhaustion — it is exhaustion of the part that was read.

`PLATEAU-WEAK` always carries a reason, and **the three reasons want three different actions**. Giving one the other's advice is wrong advice:

| `reason:` | What actually happened | What to do |
|---|---|---|
| `signal` | less than the threshold was consumable | **Grow the codebase** — more models, more endpoints, more history — then re-run. |
| `score` | the substrate *was* consumed (`plateau_consumed ≥ 0.85`) and artifacts still did not anchor | The **generators** are at fault, not your repo. Writing more models is a wild-goose chase. |
| `coverage` | round-one only READ part of the source; `[SAMPLED]` markers survive | **Raise coverage** — the code is already there and simply was not read. Never "go write more code". |

`reason: coverage` has an **empty** `weak_phases` list by construction, so a report that infers the reason from that list reads "nothing weak" and prints the DEEP message under a WEAK verdict. If you see a bare `PLATEAU-WEAK` with no reason, that is a defect in the consumer, not a verdict you should act on.

### What to do about `[SAMPLED]`

Three legitimate exits, in the order worth trying:

1. **Re-run extraction without `--lightweight`.** `--lightweight` caps Phase 2.5 at 3 base classes and skips Phases 2.7–2.12 entirely; it now records its own cap as `[SAMPLED: 3/<bases with ≥3 extenders> bases]` and names `--lightweight` in `walk_scope`, so a shallow extraction can no longer read as a complete one (`templates/phases/phase-2-profile.md § Lightweight gate`).
2. **Raise the per-category sample** in `extract-codebase-overview § Step 8` (10 files per category is the default that drives `ai/conventions.md` and the `## Project-specific` block at the top of every adapted rule).
3. **Accept the sample, on the record.** A maintainer who has read `## Coverage` and judged the sample sufficient writes into `.claude/_setup-quality.md`:

   ```
   coverage-accepted: <name>@<iso> — <seen>/<present> <unit> reviewed
   ```

   `PLATEAU-DEEP` becomes available again and the report prints the acceptance beside the verdict. This is a **human statement on the record, not a flag the tool can set for itself**, and it is scoped to the figures it names — new figures need a new acceptance.

There is no fourth exit that raises a score. Coverage may only ever **demote**, never promote: once a percentage gates a verdict, the cheapest way to move it is to cite files gratuitously, and the citation-path check catches *ghost* citations, not *padding*.

### `[SAMPLED]` failures you may see from the extraction sweep itself

Check 7 of `extract-codebase-overview/SKILL.md § Procedure`, Step 15, audits the markers rather than the prose, and fails two ways:

- **`seen < present` with no marker** → undisclosed sample. Recompute the ratio and write the marker.
- **`seen == present` but the heading carries `[SAMPLED]`** → a *false* marker. Remove it. A false `SAMPLED` makes every downstream consumer degrade for nothing, which is how a coverage signal gets switched off.

Neither is the `[EXTRACTION-WEAK]` path. Checks 1–6 fail because a section has no trustworthy content, so degrading it is right; check 7 fails because a section has content whose *coverage is undeclared* — the remedy is to declare it, and re-run the sweep once. Only if the census itself is unobtainable (no `git ls-files`, no usable `find`) does `## Coverage` become `[EXTRACTION-WEAK: coverage census unavailable]`, and even then the other twelve sections keep their content.

---

## Phase 5 audit failure modes

`scripts/audit-setup.sh "$TARGET" --mode=<MODE>` is the gate that refuses to ship a half-complete run. Output starts with `=== Phase 5 audit ===` and ends with one of:

- `summary: pass: N  warn: M` — clean.
- `REFUSED — N mandatory check(s) failed` — must fix.

### Common failures and fixes

#### `_refresh-extract.md § "<section>" is still <TBD>`

A required prose section in the refresh-extract scaffold wasn't filled. **Fix:** dispatch the corresponding extraction skill, or re-run `/setup-project --refresh` (without `--include`).

**One artifact, one name.** There is exactly one REFRESH knowledge file and it is `.claude/_refresh-extract.md`. `scripts/refresh-extract-checklist.sh` scaffolds it in Phase 0.0 — § 1 auto-inventory filled by the script, §§ 2-9 left `<TBD>` for Phase 0.2 to fill in place, §§ 10-12 recorded but not shell-gated. `scripts/audit-setup.sh` is the only reader: `:152` for presence, `:183` for the gated headings, **matched by heading name**.

If you find a `_refresh-knowledge-extract.md` in a repo, it is the residue of the older prose that named a second file with a 13-section schema of its own. No script ever wrote that name and no gate ever read it, so an agent following it produced a file nothing consumes while the file the gate *does* read stayed at its scaffolded `<TBD>`s — which is exactly the state C2b1 refuses. **Fix:** delete the orphan and re-run `/setup-project --refresh`; the checklist script is idempotent and will not wipe a partially-filled `_refresh-extract.md` unless you pass `--force`.

Two more things worth knowing before you tidy up after a REFRESH:

- **Do not delete `_refresh-extract.md` as a "temp working file."** It is the Phase 5 audit's own input. Deleting it makes C2b fail on a run that had actually completed.
- **Phase 0.2 makes exactly one write into § 1**, the script-owned section: a one-line `Extraction tally:` appended at the end. Everything else in § 1 is the script's, and everything in §§ 2-9 is replaced in place — do not renumber, do not add a section the script did not emit.

| TBD section | Fill via |
|---|---|
| ADRs preserved | Read `ai/decisions/` directly, list ADR titles + status |
| Validated user corrections | Read `ai/dynamic/feedback-learned.md` |
| Project intent | Read `CLAUDE.md` + `ai/project-goals.md` |
| Custom rules | List `.claude/rules/*.md` that aren't from any pack |
| Custom agents/skills/commands | List `.claude/{agents,skills,commands}/*.md` not from packs |
| Architecture decisions implicit in code | `extract-failures-from-history` skill |
| Detected stack + version | `extract-codebase-overview` skill |
| Migration / V1↔V2 mapping | If `--include=migration`, dispatch `extract-v1-contract` |

#### `_codebase-scan.md § "<section>" is <TBD>`

Same shape, fills via:

| TBD section | Fill via |
|---|---|
| Module map | `extract-codebase-overview` |
| Architecture pattern | `extract-architecture-deeply` |
| Conventions visible | `extract-conventions-emerging` |
| Patterns repeated 3+ times | `extract-base-class-idiom` |
| Decisions implicit | Read git log + commit messages, summarize |
| Drift between rules and code | Diff each `.claude/rules/*.md` claim vs actual code |
| Stale references | Grep `ai/*.md` + `.claude/*.md` for paths that no longer exist |
| Recommended structural improvements | LLM judgment from sections 8-14 (≥3 required on ≥1000 LOC codebases) |

#### `Section 15 has 0 structural recommendations; minimum 3 required`

The codebase is large enough that the audit demands ≥3 structural improvement proposals. Read sections 8-14 of `_codebase-scan.md` and propose concrete improvements (extracting service layer, adding pattern docs for repeated code, fixing convention drift, etc.). Each must include What/Why/Where/Effort/Risk.

#### `pack coverage — Missing rows addressed` ERR

A pack file in `_pack-coverage-report.md` is marked `Missing` and was not addressed. **Fix:** for each missing row, either (a) write the file, (b) add a `Skipped: <reason>` note, or (c) explicitly remove the pack.

#### `audit-setup.sh: command not found`

`~/.claude/scripts/audit-setup.sh` symlink missing. Re-run `./scripts/sync-to-global.sh --apply` from this repo.

---

## `/setup-project --refresh` — what it merges, and what it leaves for you

A refresh brings an installed project to the current Refract without losing a line the project
wrote. Measured on a project installed months before the delivery split, the old refresh would
have kept its backend `/add-feature` beside delivery agents it never calls; each fix below is in
the scripts (`study-existing.sh`, `merge-decide.py`, `apply-study-decisions.sh`,
`apply-baseline-sync.sh`).

**The merge.** Every installed file that differs from its pack file is a MERGE row, whatever its
length, and `merge-decide.py` decides it from its **exact base**: the pack version that a version of
the project's file, in the project's own git history, equals. With that base, the body goes through
a three-way merge, so only what the pack changed since arrives. Without one, a file holding lines
no pack wrote is deferred, never woven; a file whose every line is pack text is updated as before:

| What you see | What it means | What to do |
|---|---|---|
| a line you changed, unchanged by the refresh | the project's side of a line wins, even when the pack later rewords it | nothing |
| a conflict listed in `.claude/_merge-decisions.md` | the pack changed a line you also changed; your side was kept | read the pack's side and take it by hand if you want it |
| a `DEFER` ledger row, "not merged by merge-decide.py — …" | no exact base — the file has no history, an uncommitted edit, or no committed version equal to a pack version of its time — or the merge could not be written | commit the edit and refresh again; a file with no history is merged by hand and recorded with `apply-study-decisions.sh <target> --resolve='<pack/kind/file.md>:<note>'` |
| a `refract/findings/v1` paragraph added to a reviewer you edited | a contract section the pack marks is inserted whatever the row's verdict, no project line touched | nothing — `/task` needs it (without it the reviewer's output is never stamped) |
| `/add-feature` replaced, a `## Project-specific — carried …` section in it | the pre-orchestrator command was superseded by the delivery command; your lines moved into it and into the lane skills | check the carried lines read right where they landed |

Frontmatter is merged key by key; `merge-decide.py --check-frontmatter=<target>` refuses a value
under no key or a lost key. The AGENTS.md discipline block is merged three-way against the template
version it was copied from (`_merge-marked-block.py`).

**The ledger.** Every decision is a row in `.claude/_refresh-decisions.md`. A row is found by the
key at its own start (`` - `<key>` → ``), replaced where it stands, and a new key is appended — so a
second refresh on an unchanged tree rewrites nothing. A pack that is detected but not in the
profile is a `track/<pack> → PROPOSED` row, not an install.

**The settings.** A refresh merges no hook entry or permission denial into a
`.claude/settings.json` you edited. (An unedited copy of a settings.json Refract shipped is updated
like any baseline file, with a backup.) Hook entries the baseline wires and the project lacks — per
event, matcher and hook — and missing permission denials (`Write/Edit(ai/runs/**/reviews/**)`) are
written to `.claude/_proposed-settings-hooks.diff` with a `settings/hooks → PROPOSED` ledger row.
Apply it with `git apply .claude/_proposed-settings-hooks.diff`; `apply-baseline-sync.sh <target>
--apply --wire-hooks` (additive, backed up) wires the hooks only, not the denials. Once the
proposal is applied, the next refresh removes it and its row.

---

## The 7 simple commands — `/roadmap`, `/optimize`, `/refactor`, `/align`, `/polish`, `/audit`, `/unify-surfaces`

Top-level user surface above the detailed phased commands. Each takes optional `<scope>` (whole project if omitted, or natural-language description / explicit path) and runs deep multi-agent execution silently. NO phases / halts / ADRs / terminology surfaced — internal discipline (V1-parity, gap-count parity, idiom citation, no fabrication) is preserved but invisible. (`/refactor` is the odd one out: targeted-only, defaults to git-changed paths, and is NOT progress-orchestrated — see the flag note below.)

| Command | Concern | Stack |
|---|---|---|
| `/roadmap` | Phased completion plan for an **unfinished** project — maps every intended-but-unbuilt capability via six detectors (stubs / dangling wires / feature asymmetry / spec delta / domain table-stakes / dead-end flows), sizes + dependency-phases them into `ai/roadmap/plan.md`. Read-only by default; `--build [<N>]` builds ONE phase per run in parallel waves and halts at the phase gate. Single-codebase analog of `/migration-scan` + `/migration-plan`. | any |
| `/migrate` | V1→V2 ports (V1 wins on behaviour; V2 wins on structure) (migration pack — installs per-project via /setup-project) | any |
| `/upgrade-dep` | **One dependency, framework or runtime, from the version you have to the version you named** — any ecosystem (Node, Composer, pip / Poetry, pub, Bundler, Go modules, Cargo, Gradle / Maven, NuGet, SwiftPM). Five classes decide the ceremony (patch · minor · major-lib · major-framework · runtime); **majors are never batched**. Refuses to start without the two things that make a behaviour-preservation claim checkable: the vendor's breaking-change source for the exact span (cite-or-halt — never recollection) and a **parity oracle whose baseline is captured on the pre-upgrade tree**, chosen by `PROJECT_KIND` (suite + boot + route inventory + contract diff for `backend-*`; typecheck + build + route-mount sweep + bundle delta for `frontend-*` / `mobile-web`; **both** platform targets building plus a launch smoke for `mobile-rn` / `mobile-native` (Flutter and the native toolchains alike); exported-symbol diff for a library; golden output for a CLI). No oracle → the cheapest one is proposed, installed and committed first. Commits are staged and never mixed (manifest+lock · codemod verbatim and alone · one per breaking-change item · config re-shape), so `git revert <codemod-sha>` is a real rollback. Runtime class moves every in-repo pin together — version file, manifest constraint, Dockerfile `FROM`, CI matrix, deploy runtime — or halts; a pin outside the repo is named under `Risks:`. | any |
| `/optimize` | architectural diagnosis FIRST (layer violations, god modules, missing abstractions) + tactical sweep (clean code, refactoring, SOLID, performance, render/rebuild waste for frontend-*/mobile-* per `mobile/rules/render-discipline.md` (mobile pack v1.2+), dead code, dedup, over-abstraction). Foundation-first ordering — architectural fixes cascade and dissolve tactical findings. Backed by `architectural-diagnosis` + `refactoring-sweep` skills (code-quality pack v1.1+). New-dependency halt: a perf fix that would add a package the project doesn't already use stops for a dependency review before install (prefer an existing primitive). | any |
| `/refactor` | Targeted behaviour-preserving refactor only — closed `refactoring-sweep` vocabulary (extract-method, rename, flatten-conditional, …). No architectural moves, no perf, no dead-code sweeps. Defaults to git-changed paths when scope omitted (NOT whole-repo). Ledger `ai/refactor/ledger.md`; validator `scripts/validate-refactor-artifacts.sh`. NOT part of the progress-orchestrated flag set below. | any |
| `/align` | declared-convention enforcement: raw or banned imports past a declared wrapper, deep imports, missing required props and permission gates, file / identifier / glossary names, suppressions and ratchets, plus the owner packs' exact-equivalence rows (an existing token, catalog key or layer surface). Every row quotes its oracle; security, perf, error handling and dead code are routed to their owners. Backed by `align-detect`, `convention-oracle`, `wrapper-adoption-scan`, `naming-layout-scan`, `convention-ratchet-scan` and `find-and-align` (align pack). | any |
| `/polish` | **Stack-conditional**: frontend-* → 19-verb closed vocabulary in `ui-design-sweep` (ui-ux pack v1.1+) — tokens / wrappers / hierarchy / type-scale / rhythm / density / states / contrast / focus / iconography / motion / tap-target / cta / affordance / surface — fed by `a11y-quick-check`, `design-iterate`, `design-token-audit`, `motion-audit`. backend-* → `api-consistency-audit` (backend pack v1.1+) — 22 fingerprints: 16 closure-verb detectors drawing on a closed 15-verb vocabulary, plus 6 routed observations that emit no `closure_verb:` because they are additive capability or owned by another pack. data-* → `schema-consistency-audit` (database pack v1.1+). mobile-* → `platform-conventions-audit` (mobile pack v1.1+) + frontend fallback. **Validator** `validate-polish-artifacts.sh § check_frontend_verb_vocabulary` rejects any `closure_verb:` outside the 19-verb set. | any (PROJECT_KIND must be set) |
| `/unify-surfaces` | **Surface-type unification across the entire frontend codebase.** Sibling to `/polish`, but typed by SURFACE CATEGORY (tables / forms / headers / tabs / filters / buttons / validation) instead of by axis. For each requested category: inventories every consumer across the codebase, decides the canonical wrapper (from `_extracted-idioms.md § Wrappers` or by promoting the most-used pattern), extracts or extends the shared wrapper, migrates every consumer in **one cascade-rewrite commit per category**, verifies (typecheck + lint + scoped tests + visual-regression on non-target surfaces). Validation extracts a **3-part pipeline** — frontend validator composable + `<ErrorList>` / `<FieldError>` + API-validation-error mapper — wired as a global response interceptor. Reuse-Before-Create enforced (extracting a duplicate where a shared wrapper exists fails the verify gate). Idioms updated in the same commit. Composable with `/polish` (run `/unify-surfaces` first to consolidate wrappers, then `/polish` to polish each canonical wrapper to spec). | `frontend-*`, `mobile-web`, `mobile-rn` (halts on backend / data / library / CLI / mobile-native) |
| `/audit` | **Full-stack engineering audit — universal across stacks.** Fans out across 8 specialist axes in one pass: architecture, SOLID + clean code, security (`security-auditor` + `auth-reviewer` + `tenant-isolation-reviewer` + `secret-scan-method` + `deps-audit` + `threat-model-method`), database performance (`database-optimizer` + `query-optimizer` + `schema-reviewer`, plus the database detectors such as `n-plus-one-scan` and `query-shape-scan` when that pack is installed), runtime performance (`performance-optimizer` + `caching-architect`), **scalability + resilience (the differentiating axis — 13 scale-lens detectors stack-routed via `PROJECT_KIND`: hot-path, fan-out depth, sync I/O in critical path, single-instance bottleneck, lock contention, queue back-pressure, write amplification, tenant blast radius, capacity headroom, SLO delta, idempotency, statelessness, cold-start)** plus `system-architect` + `resilience-reviewer` agents and the **unhandled-I/O pass** (happy-path-only call sites with no error path / timeout / failure surfacing — ranks P1 correctness; same contract as align's `unhandled-io` class), infrastructure + capacity (`infra-architect` + `k8s-reviewer`), observability gaps (`observability-reviewer` + `telemetry-architect`). **Stack-agnostic by construction** — detectors are shape-based, not name-based. Same axis applies to backend (`every endpoint × RPS × cost`), frontend (`every route mount × visit-rate × LCP cost`), mobile (`every screen × open-rate × jank cost`), CLI / library / SDK (`every entry-point × invoke-rate × wallclock`), serverless (`every handler × invoke-rate × billed-ms`), data pipeline (`every step × per-batch row count × stage time`) — concrete fingerprint per `PROJECT_KIND`, full matrix in `commands/audit.md`. Polyglot monorepo support: per-subtree `PROJECT_KIND` drives routing; cross-stack fixes bundle into one plan row. **Cross-axis ranks** by `impact-at-target-scale × blast-radius × fix-cost`, NOT by axis. Tier order: P0 scale-blockers → P1 security/correctness → P2 high-leverage scale fixes → P3 architectural foundations → P4 tactical cleanup. Stack-appropriate target flags: `--target-rps=<N>` (backend/serverless/pipeline), `--target-p95=<ms>` (backend), `--target-vitals=<spec>` (frontend), `--target-cold-start=<ms>` (serverless/mobile), `--target-startup=<ms>` (CLI/library), `--target-bundle=<bytes>` (frontend/mobile). **Three output modes** (mutually exclusive): default (scan + rank + execute), `--plan-only` (writes `ai/audit/plan.md` — ranked P0–P4 fix-plan with closure verbs + `<file:line>` citations — executor handoff), `--assess` (writes `ai/audit/assessment.md` — 8-section senior-engineer narrative: what's good / improve / unify / extract / simplify / redesign / remove / optimize — reader handoff; stack-conditional rendering inlines Vue / React / NestJS / Rails / Django / etc. vocabulary from `_extracted-idioms.md`; closes with paste-ready `## Actionable next steps` routing to `/optimize` / `/polish` / `/unify-surfaces` / `/align` / `/security-audit`). Plus `--focus=<axes>`, `--skip-p4`. | any (any language, any framework, any shape — including monoliths, microservices, monorepos, polyglot) |

`/roadmap` tracks via `ai/roadmap/plan.md` (the phased plan IS the ledger — no separate projection) and shares `--status` / `--refresh` / `--exclude` / `--max-parallel` / `--allow-dirty` / `--dry-run`; it adds `--goal "<intent>"` (state intended-state inline — maps requirements with no code/doc trace yet, even ones that re-define a working feature), `--build [<N>]` (one phase per run, halt at the gate) and `--no-table-stakes`.

Progress tracking via `ai/{migrate,optimize,align,polish,audit,unify-surfaces}/progress.md` (single source of truth per command). First run builds the inventory; subsequent runs pick the next pending area automatically. Common flags shared by these six progress-orchestrated commands (`/refactor` is excluded — it is targeted-only and uses no inventory):

| Flag | Behaviour |
|---|---|
| `--status` | Read-only progress report; no work done. |
| `--resume` | Pick up the in-progress area. |
| `--reset <area>` | Mark one area pending; re-run from scratch. |
| `--refresh` | Re-scan codebase + merge into existing `progress.md`. New areas appended as `pending`; missing areas marked `archived`; existing rows (done / in-progress / blocked / pending) preserved untouched. Updates Summary counts. NO fix work performed — safe to run anytime. If `progress.md` is missing, builds it from scratch (same as first run). |
| `--re-audit` | IGNORE cached verdicts in the discipline ledger (`ai/{migration,align,polish}/ledger.md`) AND `final-report.md`. Re-dispatch the per-row loop on EVERY row (verified / done included). Rows that re-verify clean stay `verified` (no code change); rows where the fingerprint reappears flip to `halted` and are re-fixed in the same run. Use when: source changed since last audit, detector improvements, suspected drift. Combinable with `<scope>` to re-audit one area only. Combinable with `--restart` for "wipe progress AND ignore ledger AND re-audit everything". |
| `--ignore-ledger` | **TRULY FRESH SCAN.** Act as if no prior migration / optimize / align / polish was ever done. Backs up the discipline ledger + final-report + progress to `*-<iso>.bak.md`; re-discovers feature/module/surface inventory from source (NOT from ledger); re-derives V1→V2 paths (migrate); re-pins V1 to HEAD (migrate); re-classifies tiers; runs full audit loop on every discovered row; writes new ledger + final-report at end. **KEEPS** safety nets: ADR pre-check (so intentional V2 / V2-only deviations aren't silently reverted) + dead-code exclusion (no Zombie Port). **IMPLIES** `--re-audit` semantics. Use when: belt-and-braces re-verification, suspect original audit/sweep was incomplete, project structure / idioms / conventions changed materially. Cost: ~30-50% heavier wall-clock than `--re-audit` on the same scope (re-discovery cost). Combinable with `<scope>`. |
| `--restart` | WIPE progress entirely; back up to `ai/{cmd}/progress-<iso>.bak.md`; reset every area to pending; begin from the first area. Does NOT revert any commits already made (use `git` for that). Does NOT touch the discipline ledger by itself — pair with `--re-audit` for full reset. |
| `--dry-run` | Show what would change; no edits. |
| `--allow-dirty` | Proceed with uncommitted changes. |
| `--max-parallel=<N>` | Cap concurrent dispatch (default: 5–6). |
| `--exclude=<scope>` | Exclude areas. |
| `--surface-blockers` | Show halted findings explicitly. |

**End-of-run output**: brief block with findings closed, commits made, diff stats, test status. No phase numbers, no halt files, no ADR prompts. Genuine blockers (cross-repo, infra missing, user-must-decide) surface in a one-line "Blockers" section with resolution path.

For phase-by-phase or per-feature control, the detailed commands below still exist.

---

## Migration end-to-end

The complete V1 → V2 migration workflow, with every halt and gate.

### Setup (once per project)

```
cd /path/to/v2-project
/setup-project --refresh --include=migration
```

This:
1. Scans V2 codebase, fills `_codebase-scan.md` and `_refresh-extract.md`.
2. Installs the migration pack files into `.claude/{commands,rules,agents,skills}/`.
3. Creates `ai/migration/` directory with placeholder `ledger.md` and `plan.md`.

### Bootstrap the ledger (once)

```
/migration-scan
```

Walks V1 + V2, builds `ai/migration/ledger.md` with one row per portable feature. Pairs V1 paths with V2 destination paths.

Add `--record-v1-inventory` to also record the V1 lane inventory at the ledger's pin into
`ai/migration/v1-inventory/<lane>.tsv` (one file per `paired-inventory` lane, each headed with the pin `sha` and the lane
extractor's hash). It is the only command that writes that folder, and it is what lets `/compare-v1` audit V2 later with
no V1 tree (solo mode). Re-record when the pin moves (rows turn `stale-v1-inventory`) or a lane extractor changes (the
lane turns `blocked`).

### Plan the phases (once, can replan later)

```
/migration-plan
```

Reads ledger + scan-report, produces `ai/migration/plan.md` with phased execution plan. Default: auto-phases by dependency + domain. Optional flags: `--phases=N`, `--max-features-per-phase=N`.

### Per-phase execution (repeat for each phase)

This is the tightest loop. **Audit first, chain second.**

#### Step 1 — Audit the phase (you watch)

```
/migration-phase 1 --audit-only
```

Per-feature audit only. No code changes. Output: per-feature audit docs + `ai/migration/audits/phase-1.md` summary. Reveals every gap (ADD / DELETE / CHANGE) in V2 vs V1.

#### Step 2 — Read the audit

Open `ai/migration/audits/phase-1.md`. Note flags:
- **P0 / cross-repo / contract-break / write-path-mutation / security-sensitive** → ADRs needed (continue to step 3).
- **No flags** → skip step 3, go to step 4.

#### Step 3 — Draft ADRs (only if step 2 flagged anything)

```
/draft-phase-adrs 1
```

Produces ADR drafts in `ai/decisions/_phase-1-decisions.md`. Each starts as `Status: proposed`.

#### Step 4 — Review and accept ADRs

Open each drafted ADR. Edit if needed. **Change `Status: proposed` → `Status: accepted`**. The chain refuses to start while any ADR is still proposed.

#### Step 5 — Verify clean working tree

```bash
git status   # must be clean before --chain
git stash    # if anything is uncommitted
```

#### Step 6 — Run the chain (walk away)

```
/migration-phase 1 --chain
```

For every feature in dependency order:
1. Dispatch `/find-and-fix <id>` (default — light) or `/port-feature <id> --heavy --unattended` (only if audit flagged heavy triggers).
2. Pre-advance gate: re-run `parity-auditor` in verify-only mode. Verdict must be `parity-clean` (`gaps_in == gaps_closed`, no regressions, no new gaps). Else HALT.
3. On verified success: commit with `gaps_in` / `gaps_closed` recorded.
4. On halt: write `ai/migration/halts/<feature>-<iso>.md`. With `--stop-on-halt` (default), abort. With `--no-stop-on-halt`, log + continue.

After last feature, auto-invokes `/migration-gate <N>`.

#### Step 7 — If chain halted

Read `ai/migration/halts/<feature>-<iso>.md`. Fix the cause. Resume:

```
/migration-phase 1 --chain    # resumes from where it stopped
```

Or fix one feature manually:

```
/find-and-fix <feature-id>
```

#### Step 8 — Confirm phase exit

```
/migration-gate 1
```

Auto-invoked at end of chain. Re-runnable manually. Returns PASS or REFUSED with the missing artifacts list.

### Repeat for every phase

```
/migration-phase 2 --audit-only
... (steps 2-8)
/migration-phase 3 --audit-only
... (steps 2-8)
```

### Keeping up with a live V1 — `/migration-sync`

The phased flow above answers *is V2 at parity with V1 as it stands today*. It has no notion of **a V1
change** — it can report that the two trees differ, not that a refund window went from 14 days to 30.
When V1 is still shipping, `/migration-sync` is the recurring loop that absorbs what V1 merged:

```
/migration-sync                    # pull V1, absorb every unabsorbed commit
/migration-sync the orders module  # same, scoped
/migration-sync --analyze-only     # what changed and what it MEANS; no code
/migration-sync --until=v1.43.0    # absorb one release at a time
```

Cycle: **Pull → Analyze → Understand → Map → Implement → Verify → Test → Audit → Advance watermark.**

- **Pull** proves local V1 equals its remote first. Dirty V1 working copy, detached HEAD, failed fetch,
  or a local V1 ahead of the remote each halt rather than guess (`--offline` proceeds and stamps the
  record; `--no-pull` takes local HEAD as the truth).
- **Watermark** lives in `ai/migration/sync-state.md`. With no watermark and no `--since`, the command
  prints a ledger-derived candidate and **halts** — auto-adopting a bootstrap silently skips every
  commit before it. After a green `/migrate`, `--bootstrap` declares parity-as-of-now and ports nothing.
- **Classification** per commit: `behaviour` ports; `refactor-only`, `mechanical`, and `dead-v1` do not
  (carrying a V1 internal restructure into V2 is copy/paste with a better excuse); `needs: full-port`
  means V1 changed a feature V2 never had, and routes to `/port-feature` instead.
- **Implementation** goes through the existing `/find-and-fix` / `/port-feature` engines — V1 decides
  *what*, V2 decides *how* — with per-feature commits serialised in V1 commit order.
- **Completeness** is counted: `changes_in == changes_closed`, three buckets only (ported /
  intentionally-not-ported / deferred). The final audit re-reads the raw V1 diff rather than the
  command's own analysis, and re-opens rows an earlier port got wrong — `done` is not a defence.
- **The watermark advances by contiguous prefix**: the newest commit such that everything up to it is
  resolved, never the newest *ported* commit. Commits ported past a blocked one keep their work and are
  recorded as `ported-ahead-of-watermark`.

Anchors used: `v1_root`, `v1_remote` (default `origin`), `v1_branch` (default the checked-out branch's
upstream — no upstream and no anchor halts), `v1_sync_state`.

### The audit — `/compare-v1`, closed by `/find-and-fix --from-audit`

```
/compare-v1 --whole-repo                                  # paired: --v1/--v2 or the anchors' v1_root/v2_root
/compare-v1 orders --v1=../v1 --v2=.                      # one ledger row, narrowed to its V1 and V2 paths
/compare-v1 --whole-repo --v2=. --v1-inventory=ai/migration/v1-inventory   # solo: no V1 tree
/find-and-fix --from-audit=ai/audits/<date>-migration.md  # close what it found
```

`/compare-v1` is the pack's read-only parity audit. It reads V1 at the pinned SHA from a `git archive` snapshot (never the
live checkout; `--live-v1` for a V1 that is not under git, ceiling GO-UNVERIFIED), runs the `paired-inventory` engine's
eleven lanes and the six parity detectors — `surface-parity-scan`, `semantics-parity-scan`, `side-effect-parity-scan`,
`data-cutover-orchestrate`, `cutover-routing-scan`, `parity-proof-scan` — hands every row to `@parity-auditor` in refute
mode, and prints a 48-row class ledger with a NO-GO / GO-UNVERIFIED / GO verdict. Solo mode reads the recorded inventory
and never prints GO. `--mig=<dir>` says where `ai/migration` lives in a side-by-side `v1/ v2/ ai/` layout; `--runs=<dir>`
points at recorded oracle runs (cited `recorded`, never `measured`); `--classes=<family,…>` narrows the run and then it
never prints GO. Classes another pack owns are routed with an owner line: permission widening (MG-AZ-1) to
`@api-security-reviewer`, lost tenant scope (MG-AZ-3) to `@tenant-isolation-reviewer`, MG-MN-3 to backend, MG-I18N-1 to
frontend, MG-TX-1 to database, PP-5 to testing — each when that pack is installed, else tagged
`<class> (owner pack <x> not installed)`. Nothing is written into either tree; the report goes to `--out`.

`/find-and-fix --from-audit=<report> [finding-id …]` closes the report in severity order. Per finding: re-verify, a
failing-first test from the class's V-number against V1 as oracle (solo: guarantee classes only), a fix in V2's own
primitive, the lane and the owning detector § re-run until quiet, a sibling sweep, the suite. A money path, a guard, a
public contract, a data rewrite or a cutover flag stops for the user. A migration reward-hack grep refuses a fix that
edits a V1-pinned test, golden or tolerance, adds a skip, `@Public()` or `whitelist: false`, or adds a `pair-map` row
without an ADR.

### Deprecating a V1 feature — reachability first

`/migration-deprecate <id> --adr=<NNNN> --symbol=<name>…` computes reachability before it writes anything:
`migration-reachability.sh --compute` counts six axes against the pinned V1 snapshot, and the doc it writes to
`ai/migration/reachability/<id>.md` must pass `--lint`. Any live axis halts and prints the caller lines (the ADR must name
each caller and its replacement, or the feature is ported, not deprecated); a blocked axis (rg exit 2) halts and writes
nothing.

### When `/find-and-fix` runs

The 6-step internal loop:

1. **DETECT** — `parity-auditor` agent reads V1 + V2 line-by-line, returns gap list with ADD/DELETE/CHANGE labels.
2. **DECIDE** — V1-parity by default. Surface to user ONLY for: P0 cross-repo / security regression / V1-source undeterminable. Cosmetic / locale / V2-only-extras → silent code-edit.
3. **FIX** — apply edits. Includes ADR pre-check: scan `ai/decisions/` for accepted ADRs documenting V2 deviations; if found, preserve V2 (don't revert).
4. **RE-DETECT** — re-dispatch auditor in verify mode against the original gap list. HALT unless `gaps_in == gaps_closed`.
5. **VERIFY** — run project's typecheck + lint + parity tests.
6. **RECORD** — update ledger row with `gaps_in` / `gaps_closed`, write audit verdict.

### What `find-and-fix` does NOT ask

- Cosmetic deviations (empty cell text, swatch vs picker)
- Locale key drift (rename to V1 keys silently)
- V2-only extras (remove silently unless ADR exists)
- Permission-gate divergence where V2 matches V1's intent

It only asks for:
- Cross-repo blockers (V2 fix needs API change)
- Security/privacy/legal regressions in V1 that V2 fixed (rare)
- V1 source genuinely undeterminable (file missing, no caller)

---

## Align (declared-convention enforcement) end-to-end

Finds live sites that break a convention the project already **declares** — a lint rule at `error`, a human-written line in `ai/conventions.md`, an ADR, the glossary, the token set, a named wrapper — proves each against the line that declares it, and closes the align-owned rows with EQ / VC / FN proof. 34 classes, AL-01…AL-34, one owner each (`align-detect` § The class ledger). Security, performance, data, error handling, dead code, SOLID and complexity are not align classes: each prints one owner line and its rows route to that pack's fix command. Same atomic-fix discipline as migration; turned inward. **Opt-in via `--include=align`**; never auto-loaded.

For the full step-by-step workflow + commands + flags, see `docs/COMMANDS.md` § "Codebase alignment — enforce the conventions you already declare". This section covers the load-bearing internals.

### Setup (once per project)

```
/setup-project --refine                  # writes the declarations down when none exist (optional)
/setup-project --include=align
```

What this does:
1. Installs the align pack into `.claude/{commands,rules,skills,agents}/` and its two patterns into `ai/patterns/`.
2. Identifies `PROJECT_KIND`, which decides the owner detectors `align-detect` can dispatch (ui-ux, frontend, backend, when installed; code-quality always).
3. Creates nothing under `ai/align/` until the first `/align-scan`.

The inventory falls back `_extracted-idioms.md` → `codebase-profile.md` → `ai/conventions.md`; a project with no declaration prints every align class `N/A (no declared convention)` — a reduction, never a halt.

### The phased loop

```
/align-scan            → ai/audits/<date>-align.md + ai/align/scan-report.md + ledger rows at detected
/align-plan            → ai/align/plan.md (routed / pending rows stay out of the phases)
─── per phase N ───
/align-phase N         → find-and-align per row (manual)
/align-gate N          → 17-check exit gate
─── after last phase ───
/align-final           → ai/align/final-report-<date>.md
```

Or per-phase fast flow (mirrors `/migration-fast` — one phase per command, scan + plan must have run already), or skip the phases with `/align --from-audit ai/audits/<date>-align.md`:

```
/align-scan
/align-plan
/align-fast 1          # phase 1: disjoint-scope waves, sweep gate per wave, auto-gate
/align-fast 2
/align-fast 3
... (per phase from plan)
/align-final
```

### The oracle and the audit

`convention-oracle` § 0 builds the oracle map once per run (`oracle-map.py`, stdlib Python, `python3 -I`, writes only under `$RUN`): rules per tool and package with severity and whether CI lints the package (T1 / T1-warn / T1-noci), human-written normative lines (T2), lines inside `/setup-project`'s generated markers or from `codebase-profile.md` (T2g — proposals until ratified), `[CONTESTED: …]` and `## Unsettled conventions` rows, wrappers, workspace exports, versions and inline suppressions. `/align-scan` then dispatches the four align detectors and every installed owner detector, drops candidates whose quote does not resolve (AL-01), refutes the rest in a separate verifier, and prints all 34 AL rows with the verdict ALIGNED / ALIGNED-UNVERIFIED (n) / DRIFT. A split nobody declared is a BIMODAL block with 0 ledger rows.

### Verification re-runs — `--re-audit`

`/align-fast <N> --re-audit` and `/align-final --re-audit` mirror migration's `--re-audit`. Discards cached `status: verified` verdicts and re-dispatches the detector on every row including verified ones. Use it to verify done work is still correct — catches false-verified rows, drift since the gate, or detector improvements that surface previously-missed gaps. Re-detected rows whose fingerprint reappears flip to `halted` and fast re-fixes them in the same run; rows that stay clean stay `verified` (no code change).

### Heavy-tier reviewer-approval (v1.5+)

Heavy-tier rows pause for reviewer approval before they can flip to `done` / `verified`. Real protocol:

- **Ledger field**: `reviewer_approval: <name>@<iso>`. Empty = pending.
- **Status**: row enters `pending-review` after fix + verify; stays there until field is populated.
- **Halt file**: `ai/{migration,align}/halts/<id>-pending-review.md` — what to verify, who's the reviewer, how to approve.
- **Default reviewer**: `CODEOWNERS` for the row's scope OR `default_reviewer:` in `ai/{migration,align}/_anchors.md`.
- **Override**: `--reviewer=<name>` on `/migration-fast` / `/align-fast` / `/port-feature`.
- **Timeout**: 7 days default; row stays pending-review past timeout (no auto-fail). `/migration-status --blockers` surfaces stalled rows.
- **Approval**: reviewer adds `reviewer_approval: <name>@<iso>` to ledger row + commits.
- **Gate behavior**: rows with non-empty `reviewer_approval` flip from `pending-review` → `done`/`verified` on next `/migration-gate` / `/align-gate` run.

### Mid-port tier promotion (v1.5+)

`/migration-promote-tier <id> <new-tier> [--reason=]` and `/align-promote-tier <id> <new-tier>` change a row's tier mid-fix. Used when the agent realizes scan classified the row wrong.

- **Promotions** (trivial → standard → heavy) backfill required artifacts automatically.
- **Demotions** require `--reason=`. Forbidden (migration): P0 rows, cross-repo blockers, contract breaks, write-path mutations, security rows below standard, critical-severity rows below heavy. Forbidden (align): an AL-15 permission / tenant / auth gate row, or a VC row on a shared component, below heavy.
- **History**: every promotion/demotion writes to `ai/{migration,align}/_history.md`.

### Cross-repo task tracking (v1.5+, migration-only)

`/cross-repo-task` registers + tracks + drains cross-repo blockers. Subcommands: `register`, `list` (`--stale`), `update`, `close`, `reopen`, `drain`. `register` captures the `expected_contract` and generates a paste-ready upstream-request file (`ai/migration/cross-repo-requests/<id>.md`); `drain` contract-checks before flipping a feature `done` (so `close` alone never does); `reopen` recovers a premature closure. Registry at `ai/migration/cross-repo-tasks.md`. `/migration-final` forces INCOMPLETE while any task is open.

- `register <feature-id> "<description>"` — creates task ID, links blocked feature, sets row to halted with cross-repo reason.
- `drain` — re-runs `/find-and-fix` on rows whose blockers landed.

Use when a port halts because a sibling repo needs to ship something first. Without this, cross-repo halts orphan rows in the ledger indefinitely.

### Oracle / idiom drift detection (v1.5+)

`/migration-scan` and `/align-scan` compare oracle file hashes against the prior scan's recorded hashes — for align, every file an `oracle:` or `idiom_cited` row points into (`_extracted-idioms.md`, `ai/conventions.md`, `ai/architecture.md`, ADRs, lint configs, the glossary). If anything changed:

- Scan-report includes "Oracle drift detected" section listing changed entries + affected ledger rows.
- `/migration-replan --include-drifted` / `/align-replan --include-drifted` re-phases affected rows.
- `verified` / `done` rows flip back to active states ONLY if the change materially affects them (signature change, primitive replaced, architectural rename); cosmetic changes leave them alone.

### Oracle provenance + human approval (2026-06-07)

The extraction artifacts (`_extracted-idioms.md`, `_extracted-codebase.md`, `_extracted-business.md`, `_refine-extract.md`) carry two trust layers (spec: `templates/phases/phase-2-profile.md § Provenance discipline` + `§ Oracle approval`):

- **Claim-level provenance**: every claim is `[found: <path:line>]` (a resolving citation counts as the marker), `[inferred: <basis>]`, or `[unconfirmed]` (`_extracted-business.md` uses the equivalent `[CONFIDENT]/[INFERRED]/[UNKNOWN]`). Phase 4 generators anchor rules only to `[found:]`; migration/align oracle readers treat `[inferred:]` rows as needs-source-check and never close an audit finding against an `[unconfirmed]` claim.
- **File-level approval stamp**: `approved_by:` / `approved_hash:` frontmatter — empty at generation, stamped by a human reviewer after reading. Regeneration preserves the lines; a body-hash mismatch flags "changed since approval". Surfaced by `/setup-project-health` check 9 (warn-only — advisory for solo projects, a visible review guarantee for teams).

**Why**: the oracle is what every generator and audit trusts — an inferred claim presented as found there is the Trusted Summary anti-pattern applied to our own pipeline.

### Plan-independent spot-check — `/align-recheck` and `/migration-recheck`

These are the bypass-the-ceremony commands. **No plan, no phase, no ledger required.**

- Take a **natural-language description** (`the sidebar`, `the orders module`, `customer tabs`) OR an explicit path. The agent reads `codebase-profile.md` + idioms + architecture and semantically resolves the description (same intent-interpretation model as `/add-feature` — not keyword matching).
- **Ignore the migration/alignment workflow entirely.** No phase number, no plan dependency, no required prior scan.
- **Scan source FRESH.** For migration: V1 + V2 parity audit. For align: `align-detect` scoped to the area — the four align detectors plus every installed owner detector, the AL-01 quote check, refute-before-report.
- Run the same per-feature / per-row loop as `/find-and-fix` / `/align-phase` (for align: `find-and-align`, ROUTE → DETECT → DECIDE → FIX → VERIFY → RECORD). One commit per fix.
- **Fix in place** when drift is found; pass `--re-detect-only` for read-only inspection.
- **Best-effort ledger update**: if a ledger exists, matching rows are updated; if not, the command leaves the ledger alone. Pass `--register-ledger` to register new findings into the ledger as part of the run.

Confirmation flow: confident → silent (with summary preamble); ambiguous → halt + ask which match you meant; nothing-found → halt + suggest narrowing.

Examples:
```
/migration-recheck the sidebar
/migration-recheck the page builder
/migration-recheck the customer tabs in the dashboard
/migration-recheck --phase=3                        # loop every feature in phase 3 (done rows included; status preserved unless drift surfaces; NO rollback)
/migration-recheck --phase=3 --re-detect-only       # phase-wide drift report, no edits
/align-recheck the orders module
/align-recheck the navigation header --re-detect-only
/align-recheck the auth pages --register-ledger     # also tracks findings
```

`/migration-recheck --phase=<N>` is the **non-rollback alternative** to `/migration-rollback <N>` + `/migration-fast <N>`. Reach for rollback+fast when you want a full re-port from scratch; reach for `--phase=<N>` when you want detect-and-fix-in-place that leaves clean done rows alone and only re-touches rows where fresh audit surfaces drift. Plan + ledger are required in this mode (it's the one mode where the command depends on the migration plan).

This is the user's manual override / safety check + the "I just want this area cleaned up" tool — independent of whether the formal migration/alignment workflow has been initialized for the project.

### When `/align-phase` runs

Each row goes through `find-and-align` (mirrors `find-and-fix` for migration, with a proof ladder in place of parity tests):

1. **ROUTE** — a row another pack owns moves to `routed (<fix command>)` with its audit id and no commit (`/security-fix`, `/perf-fix`, `/db-fix`, `/quality-fix`, `/frontend-fix`, `/backend-fix`, `/polish`, `/unify-surfaces`, `/optimize`, `/refactor`). A generated (T2g) oracle → `pending-ratification`.
2. **DETECT** — re-run the row's `detector_cmd`. 0 hits while the rule matched files → `archived-pre-existing` (aged out); a rule matching 0 files halts `re-detect-vacuous`; a quote that no longer resolves halts `oracle-gone`.
3. **DECIDE** — the proof class: **EQ** (exact — the token's value in every theme and one property family, the wrapper's defaults, an existing catalog value whose key resolves in every locale), **VC** (visible — waits at `pending-approval` for a human `approval: <name>@<iso>`), **FN** (a declared idiom added, proven by a behaviour test that fails first).
4. **FIX** — rule first where expressible; only the matched expression and the verb's footprint; touch only `scope`. Tests, snapshots, fixtures, the class's lint config, baselines and oracle files are read-only.
5. **VERIFY** — the ladder L0–L13: `align-sweep-gate.py` (oracle, approval, diffkind, lock-paths, scope, redetect, consistency, names, roundtrip, ratchet, lock-count, vacuous) plus lint / types / build / scoped tests, and the zero computed-style or compiled-CSS diff (EQ) or the approved visual diff (VC). A `NOT RUN` step never counts as PASS.
6. **RECORD** — `status: fixed`, `commit`, `gaps_closed`, `proof_class`, `proof`; one row = one commit.

### Closure-verb vocabulary (21 verbs)

| Group | Verbs |
|---|---|
| Structural (5) | `remove`, `inline`, `dedupe`, `rename-comment-out`, `replace-with-shared` |
| Functional (16) | `add-gate`, `parameterize`, `escape`, `move-to-secrets`, `add-validator`, `parallelize`, `batch`, `project-columns`, `add-index`, `cache-with-explicit-ttl`, `extract-to-shared`, `split-extract`, `inline-magic-to-named-const`, `inline-filter-to-query`, `bump-dep`, `rename` |

A verb outside this list = NOT alignment. Route to [`/refactor`](../commands/refactor.md) / the primitive's owner ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 10) / a feature flow. The security, perf and validation verbs serve only the owner carve-out (the performance or database pack absent, an idiom the oracle names, a baseline measured by a failing-first test); an owner row is otherwise routed.

**Functional verbs USE declared idioms.** An `add-gate` uses the project's declared gate (`<Can>` or its equivalent); a `rename` applies the declared naming rule. Inventing a NEW gate / wrapper / helper is forbidden — `check_added_lines_cite_idioms` and `check_no_new_symbols` halt the gate.

### What `/align-phase` does NOT ask

- Cosmetic deviations from convention (the closure verb and proof class are on the row)
- Whether the convention is right (the oracle IS the validation; an undeclared one is not a row)
- Whether to keep a raw import where the wrapper exists (the closure verb is `replace-with-shared`)

It only halts on:
- The fix would change observable behaviour beyond the row's proof class → reclassify VC, or route to `/refactor`.
- The wrapper or helper the oracle names doesn't exist, or lacks the capability the raw call uses → `/setup-project --refine`, or `/unify-surfaces` for a wrapper gap.
- A heavy-tier row's impact analysis surfaces a consumer the planner missed.

### Validator script — `validate-align-artifacts.sh`

The script (`scripts/validate-align-artifacts.sh`) ships mechanical checks; the rest stay agent-side (they need runtime tooling — re-running detectors / the test suite / a11y / bundle). Universal callable from any tool's hook system, CI, or pre-commit.

**Shipped per-row checks (mechanical)** — derived directly from the script:
1. `check_evidence_resolves` — every row's `<path:line>` resolves at the cited line.
2. `check_no_handwaves` — refuses `etc.` / `...` / `several` / `multiple endpoints` / `N+ items`.
3. `check_al_class` — an AL id (AL-01…AL-34), or a legacy class name the legacy map reads.
4. `check_oracle_cited` — the row's `oracle:` quote resolves in the cited file, or its rule id is declared ("The Invented Convention").
5. `check_closure_verb_in_vocab` — verb in the 21-verb closed list.
6. `check_no_new_symbols` — `git diff <phase-base>..HEAD` added lines show no new exports the oracle does not name (fail-closed under `--strict`).
7. `check_net_lines_structural` — structural rows ≤ 0 net.
8. `check_scope_boundary` — touched files ⊂ row.scope, over every commit of the row.
9. `check_proof_class` / `check_vc_approval` — a fixed row carries `proof_class`; a VC row carries `approval: <name>@<iso>` written outside the fix commit ("The Self-Signed Visual").
10. `check_owner_routed` / `check_side_state` — a security, performance, database or code-quality row is `routed`, never closed here; side states carry their fields.
11. `check_added_lines_cite_idioms` — functional rows that ADD code cite `idiom_cited` ("The Reinvented Idiom").
12. `check_oracle_unmodified` — the diff must not touch an oracle file ("The Oracle Drift").
13. `check_scope_code_smells` — greps each scope file for empty `catch{}` / `except: pass` (FAIL) + debug prints (WARN).
14. Legacy rows only: `check_security_tier_minimum`, `check_perf_baseline_present`, `check_security_assertion_present`.

**Shipped run-level checks (mechanical)**:
- `check_scan_report_evidence` — `ai/align/scan-report.md` (or `--scan-report=<path>`) carries a status line for every AL class (Trusted-Summary guard).
- `check_progress_ledger_reconciliation` — `progress.md` may not mark a module `done` while the ledger holds non-terminal rows in its scope (false-complete guard).
- `check_actionable_next_steps` — if a `final-report.md` exists, it must end with a paste-ready `## Actionable next steps` section.

**The sweep gate** (`find-and-align/scripts/align-sweep-gate.py`) carries the run checks: line-level scope, re-detect zero, one way per pattern, test lock, emitted names, value round-trip (with the ui-ux pack's `token-map.py`), ratchet shrink-only, non-vacuous, coverage.

**Still agent-side**: ledger completeness, mechanical-green-at-HEAD and boot, the zero computed-style evidence, per-tier artifacts, parallel-consistency.

Usage:
```
scripts/validate-align-artifacts.sh --phase=<N>
scripts/validate-align-artifacts.sh --finding=<id>
scripts/validate-align-artifacts.sh --all
scripts/validate-align-artifacts.sh --strict
scripts/validate-align-artifacts.sh --check=<name>
```

The full phase-exit gate matrix (script-enforced where possible + agent-side where not) lives in `align-gate.md`.

Returns non-zero on any fail. Wire into pre-commit / CI / tool-specific hook (Claude Code: `.claude/settings.json`; Cursor: `.cursor/hooks.json`; Copilot: GitHub Actions; Aider/Codex/Gemini: `.git/hooks/pre-commit`).

### Idiom-gap recovery

If `/align-phase` halts repeatedly with `missing-idiom` reasons (e.g., several AL-15 rows need a permission gate the project never declared), the right move is NOT to invent the idiom inline. When the code has it, declare it; when it does not, its owner builds it first (`/add-feature` or `/security-fix` for a permission gate — [`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 10), then declare it:

```
/align-park <id> --blocker=idiom-missing
... (close current phase if other rows are fixable)
/add-feature <the gate>                   # build it when the code lacks it, with its ai/declared-idioms.md row
/setup-project --refine                   # declare the idiom the code now has (a human ratifies generated lines)
... (review the refined idioms)
/align-unpark <id>                        # revive the parked finding
/align-phase <N> --start-from=<id>        # retry
```

This keeps the alignment effort honest: the declaration is the oracle; gaps in the oracle surface as parked rows, not silently-invented abstractions.

---

## Universal commands

### `/do <description>` — meta-router

Single entry point. Take any natural-language description; agent picks the right specialized command via intent + stack + available-commands; dispatches.

- **High confidence** → silent dispatch with 1-line preamble.
- **Medium confidence** (ambiguous target) → ask one clarifying question.
- **Low confidence** → halt; list available commands matching keywords.

Forwards the user's description verbatim to the picked command. Logs every dispatch to `ai/_history.md`.

Use cases:
```
/do enhance the sidebar           → /enhance-ui
/do add a refund button           → /add-feature
/do fix the order list crash      → /fix-bug
/do clean up the auth module      → asks: align? enhance? migration-recheck?
/do audit security                → /security-audit
/do https://trello.com/c/NBswBsfN → /task   (task-tracker URL / key / `next`)
```

### `/task <ref>` — pull a ticket → execute → write back

Provider-agnostic task executor (Trello / Jira / Linear / GitHub Issues). `<ref>` is a
card/issue **URL**, a **key** (`PROJ-128`, `#57`, `trello:<id>`), or **`next`** (top unstarted
item assigned to you). Full setup + troubleshooting: [`TASK-PROVIDERS.md`](TASK-PROVIDERS.md).

End-to-end:
```
/task https://trello.com/c/NBswBsfN
  → resolve provider (trello, from URL host)
  → load .env; use the trello MCP, or fall back to REST if it 401s (stale env)
  → fetch + normalize → TaskSpec (title, description, AC, subtasks, attachments, statusFlow)
  → ingest attachments → .claude/tasks/trello-NBswBsfN/
  → move card → "in progress"
  → study + brief → questions (and, under plan: approve, the OK) asked ONCE, here
  → route (labels / fixLists / /do --route-only) → the routed command via the Skill tool (/add-feature, /fix-bug, …)   — no stop mid-run (askPolicy)
  → close against requirements.md: every line built / answered / skipped by a role; every action ×
    kind of record, the card's gaps, the records that already exist (requirements-check.py)
  → task-file.py record → Actions, Gaps, What already exists committed in the task file
  → verify each AC → how-to-test comment (✓/✗ + commit/PR to you) → move card → "Need Testing"
  → one end report: the run's own decisions (approve / send back) + the parked questions + the
    notes that wait before production
```

Flags: `--prompt-only` (emit a paste-ready prompt and stop — no run, no write-back),
`--to=<command>` (skip `/do`, dispatch directly), `--no-writeback`, `--review-only`, `--here` (a call that
builds more than one card builds them in this session instead of a session each).

Setup once per repo: creds in `.env` → `scripts/detect-mcp.sh <repo> --apply` → launch with
`set -a; source .env; set +a` (the editor expands `${VAR}` from the shell, not `.env`). Drain a
queue with `/task next --drain`: each card is built in a session of its own.

**Why the card's chain is checked, not trusted.** Measured on a project that ran `/task` daily for a
month: 0 of 22 card runs reached the routed command, no plan critic read a design, a second reader
ran on 2 cards in 21, and every card still closed — the closure check read only the requirement
list. Then reviewers wrote records by hand that passed. So the record rests on what the builder
does not write — git, and each reviewer's output as Claude Code recorded it:

| Step | What holds it | What refuses |
|---|---|---|
| The routed command runs | `/task` invokes it with the Skill tool; it writes `run.json`, `design.md`, `review.md` into the record folder (`ops-local/refine/<card-key>/`) | no `run.json` → the card does not close; a stale command, reviewer or check → `Stale install: …`, before the card moves |
| The design is read before code | `plan-critic`, every tier but trivial | code committed before the `design-review` stage's head |
| Tests come first | a `red` stage naming the `cmd` whose failing run `test-lane.sh record` logged (`/fix-bug` every tier, `/add-feature` above T0) | no `red` stage, no non-zero run of its `cmd` between the dispatch and the stage, the stage after `build`, or product code before its head |
| The change is verified by someone else | `@verifier`'s acceptance verdict, stamped by `persist-verdict.sh` from its own transcript (the same tiers) | no `verdict.json` (the hook not wired — the refresh says VERIFICATION IS OFF), a verdict not stamped by the hook, `FAIL`, or STALE |
| Every reviewer ran | the reviewer ends with a `refract/findings/v1` object; `persist-review.sh` (SubagentStop) validates it against `.claude/schemas/findings.schema.json` and the posting bar, stamps signer, scope and round, and writes `ai/runs/<run_id>/reviews/<agent>-<lens>.json` | no object → `reviews/<agent>.no-findings.json` and "dispatch it again"; no `agent_transcript_path` (a record piped in by hand) → exit 2; `Write`/`Edit` under `ai/runs/**/reviews/**` → denied by the baseline settings |
| No dictated review | `judge-bash-guard.sh` lints a dispatch to a review lens whose brief names a run | a brief that hands over ready-made findings or says "return exactly this JSON" |
| The record holds | `requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>` — each stamp held to the reviewer's own transcript, stages in git order, every finding `fixed <sha>`, `decided` or `asked` | exit 1 with a `RECORD …` line per gap |
| It holds for this session | `card-record-gate.sh` (PreToolUse `Bash`, `mcp__.*`) runs the main checkout's check with the hook's own `session_id` and `transcript_path`, never `CLAUDE_CONFIG_DIR` — the record and the list (`--record-only` beside the project's `closureCheck`), then `task-file.py check --stage=close` and gate-check's recorded FAILs and G0, all inside one budget, `REFRACT_CARD_GATE_TIMEOUT` (default 240 s, at most 280 s, under the 300 s `timeout` of its wiring) — a check still running at its end refuses | `gh pr create` / `gh pr new` run as a command — never named as text in a commit message, an echo or a grep pattern — in any form an ordinary shell command takes (gh by path, escaped, quoted, through `$GH`, inside `bash -c`, `-R` before or after `pr`, any whitespace, a `\` line continuation, quoted or escaped words) — not deliberate evasion (a shell function or alias wrapping gh, a script, a python subprocess), which the gate does not chase — `gh api …/pulls` with fields or `-X POST`, GraphQL `createPullRequest`, curl POSTing to `api.github.com/repos/…/pulls`, the GitHub MCP PR tool, a Trello REST move to `reviewListId`, a tracker MCP move to the review list; a PR whose branch or title prefix names a card no record folder holds (the body is never read; a card merged into the base or with no worktree is not checked) |

A card whose reviewers ran in another session is refused, and the message names that session
(`claude attach <id>`, `claude --resume <id>`). A copy of the check older than record 8 blocks as a
stale install. The record format, every refusal and the limits of what is caught:
[`card-run-record.md`](../templates/snippets/card-run-record.md) § 8.

### When a run asks you — `askPolicy`

One project setting, `askPolicy` in the tracked `.claude/task-flow.json`, decides every stop for the
person, in every command and agent ([`ask-policy.md`](../templates/snippets/ask-policy.md)):

| Field | Values | Says |
|---|---|---|
| `technical` | `decide` · `ask` | a technical choice is made from the project's rules, structure and best practice, or asked |
| `business` | `ask` · `decide-and-report` | a rule nothing written settles, money, who may do what: asked, or decided and listed |
| `plan` | `approve` · `no` | the brief waits for the person's OK at the start, or not |
| `midRun` | `park` · `ask` | a question met mid-build holds only its piece while the rest is built, or waits in the session |
| `report` | `end` · `none` | one list of the run's own decisions at the end, each to approve or send back |

- **Absent → today's behaviour** (`ask`, `ask`, `approve`, `ask`, `none`): the global commands are
  live symlinks, so a project that never chose does not start deciding on its own. `/setup-project`
  writes the recommended policy (`decide`, `ask`, `approve`, `park`, `end`) only in CREATE mode
  (`task-file.py policy --init --apply`, from `apply-baseline-sync.sh --mode=create`); a refresh or
  an enhance never sets one, names the command that does in its final report, and keeps a project's
  own. `planApproval` still reads as `plan`.
- **Always asked, whatever the policy:** deleting data or history, production, money moved, a
  migration on live data, a one-way door, and a tier's human gate (`/add-feature` T3 H1/H2).
- **The gate:** under `report: end`, `task-file.py check <file> --stage=close --record=<folder>`
  refuses a task with no `## Decisions` list (or `None` beside rows, or with no reason), a
  `decided by the run` line whose backticked key is not listed, a `sent back` verdict with no
  `· resolved <sha>`, a `## Questions` row answered by `the run` or a review
  finding closed `decided` that the list leaves out, and a record folder without the
  `decisions.md` that `task-file.py report` writes. A step parked on a question (`--skipped
  "parked on Q<n> — …"`) holds only itself; the close refuses while the question is still parked.
- **One run, more questions:** "ask me" anywhere in a request (a negation touching it aside), or
  `--ask`, asks more for that run only; nothing in a request asks less.

### `/merge-to <target> [<PRs>]` — merge when you decide, check the combination first

Level D: only a person types it. It merges the PRs you name, in numbers or in words («اللي
فتحتها» / "the PRs you opened"), into an integration or release branch, after checking what they
break together and with what the target already holds:
```
/merge-to staging the PRs you opened
  → resolve the PRs → show the list, confirm once (numbers skip the question)
  → order by migration name; rename an incoming one that sorts before the target's
  → staging holds main first: merge/main-into-staging goes in first when it lags
  → combined tree: origin/staging + every incoming PR, in a worktree, never pushed
  → conflicts → merge/<branch>-into-staging, merged (never cherry-picked), resolved file by file
  → stage 2 over the incoming diff · coverage-gap --diff · overlap review (read-only)
  → merge in order → report: merged, conflicts, combined test, findings, "ready for your word"
```
Never deploys and never runs the full suite. `--dry-run` stops before anything is pushed or
merged. Full contract: [`commands/merge-to.md`](../commands/merge-to.md).

### Intent gates (on specialized commands)

Major commands now have a Phase 1 "Intent gate" that detects when the user's description doesn't match the command's scope, halts, and suggests the right alternative:

| Command | Halts when description suggests | Suggests |
|---|---|---|
| `/add-feature` | "enhance / improve / polish / cleaner" | `/enhance-ui` |
| `/add-feature` | "fix / broken / wrong" | `/fix-bug` |
| `/enhance-ui` | "add / new / create / build" | `/add-feature` |
| `/enhance-ui` | "redesign / rethink / re-theme / new visual language" | `/redesign` (rethink one page in the language) or `/art-direct` (invent a new language) — `/design-first` when which of the two is not yet clear, since it runs the language-or-composition test rather than asking you |
| `/fix-bug` | "enhance / improve / polish" | `/enhance-ui` |
| `/add-page` | similar | similar |
| `/add-component` | "test in isolation" | `component-playground` skill |
| `/add-endpoint` | "fix / broken" | `/fix-bug` |
| `/optimize-query` | "add / new" | `/add-endpoint` or `/add-migration` |
| `/security-audit` | "fix the auth bug" | `/fix-bug` |

User can override ("no, run /add-feature anyway") — the run summary flags the override.

### Gap-fill commands (v1.5+)

| Command | Pack | Purpose |
|---|---|---|
| `/run-tests [<scope>]` | testing | Detects runner; runs scoped or full suite; reports pass/fail/coverage. Called by `/align-phase` and `/migration-fast` VERIFY steps. |
| `/tdd [<feature>]` | testing | Red→green→refactor TDD loop via the `tdd-orchestrator` agent — failing test first, minimal pass, refactor under green. |
| `/deploy-stage` | devops | Deploy to staging. Pre-flight + detect mechanism + monitor 5min + halt on red. |
| `/add-runbook <name>` | documentation | Author ops runbook with mandatory verify-after-each-step + rollback section. |
| `/migration-promote-tier <id> <tier>` | migration | Mid-port tier change. Backfills artifacts on promotion. Demotion forbidden for security/P0/cross-repo. |
| `/align-promote-tier <id> <tier>` | align | Same as above for align findings. |
| `/cross-repo-task` | migration | Register / list / drain / reopen cross-repo blockers when ports halt due to upstream changes; captures the expected contract + generates a paste-ready upstream request. |

## `/delegate` — refusals, exit codes, and the empty diff that isn't

`/delegate` is the one command that *uses* another AI CLI rather than configuring one. Its mechanical half is [`scripts/delegate-relay.sh`](../scripts/delegate-relay.sh), which refuses in six distinct ways. Every refusal below is the relay declining before anything is dispatched — nothing was launched, nothing was edited.

### Relay exit codes

| Exit | Meaning | What to do |
|---|---|---|
| `0` | relay ran; implementer exited 0; `result.json` written | Review the diff. The run is not finished until you do. |
| `1` | relay ran; implementer failed / timed out / moved HEAD; `result.json` written | Read `result.json` — this exit is still an evidenced run, not a crash. |
| `2` | usage error; **no result written** | Includes `--model` missing for an implementer with no safe default, and `--session` on a CLI whose resume flag shape is unverified. |
| `3` | target CLI not installed or not runnable | `delegate-relay.sh --list` shows what is actually on `PATH`. |
| `4` | git preflight failed — not a work tree, or dirty without `--allow-dirty` | Commit, stash, or pass `--allow-dirty` (the relay then fingerprints the pre-existing dirt so touched-files stays a true delta). |
| `5` | `--read-only` refused — this CLI cannot be shown to enforce it | Drop `--read-only`, or pick an implementer with a native read-only mode. |
| `6` | **self-target refused** — see below | Exercise the relay against a throwaway repo, or pass `--allow-self` if you meant it. |
| `9` | internal guard tripped — a non-read-only `git` subcommand was attempted | This is the relay refusing to write history. Report it; do not work around it. |

### Exit 6 — "refusing to delegate against the relay's own repository"

Pointing `/delegate` at the Refract clone itself is refused by default. The reason is concrete rather than hygienic: the relay writes its artifact directory **inside the target tree**, so an implementer that commits there commits the relay's own evidence, and one `git add -A` sweeps brief, logs and shim into that commit. Worse, a commit empties `git status` and moves HEAD, so `touchedFiles` and `delegate.diff` both go blank at exactly the moment the invariant broke — an empty diff that reads like nothing happened.

The check compares the relay's own `git rev-parse --show-toplevel` against the resolved `--repo`; only that one comparison is conditional. The three fixes it motivated are **not** conditional and apply in your repo too: the diff is taken against the **pre-run HEAD** (`git.diffBase`), the artifact directory ignores itself via a `.gitignore` holding a single `*`, and any commits the implementer made are surfaced in `git.commitsAhead` / `git.commits`.

**Fix:** run it against a throwaway repo (`commands/delegate.md § Exercising the relay itself` ships the sandbox recipe; `CONTRIBUTING.md § 4. Recipes → Exercise the delegate relay` carries the same one). `--allow-self` is the one explicit door, and a run that uses it stamps `selfTarget: true` into `result.json` so the artifact carries the fact.

### "It says `committed: false` — so nothing happened?"

No. `committed` is hard-coded `false` and `landedBy` hard-coded `null`; they are the contract stating *the relay did not commit*, never *nothing was committed*. **`git.headMoved` answers the second question**, and `git.commitsAhead` / `git.commits` say what landed. Resolving `"committed": false` against `"headMoved": true` the wrong way is how a committing implementer used to disappear from its own report.

### "`--read-only` was accepted, so the run was safe"

Read-only here is a **tri-state tripwire, not a guarantee**. The relay re-probes `<cli> --help` before it claims a CLI has a read-only mode, and refuses with exit `5` when it cannot show one. Read `result.json`'s `readOnly` object — `requested` / `enforcement` / `helpProbe` / `violation` — rather than the flag you typed. Every implementer edits as your user, with your credentials, in your tree; if a run must not be able to touch the host, use a container or a throwaway worktree.

### "The relay rejected `--to=`"

Two flag surfaces, two vocabularies. `--to=` is the **command** surface; the relay's is `--implementer=`, and it rejects `--to=` outright (`unknown arg`, exit 2). `--plan` is likewise command-only — it is handled in Phase 3.5 and the relay never sees it. Everything else passes through unchanged. Any translation that shells out to the relay must do that rename or the run dies at argument parsing.

`scripts/test-delegate-relay.sh` pins the self-target refusal and the commit-visibility fields in 9 sandboxed cases / 55 assertions, every repo built under `mktemp -d` with a throwaway `$HOME`. It is one of the gates `.github/workflows/quality-gates.yml` runs on every push.

---

## `/ui-sweep` — project-wide UI/UX specialist

The deep UI/UX command. Goes beyond `/align-scan`'s declared-convention checks — adds quantified coverage metrics, visual hierarchy analysis, cross-surface consistency, visual baselines + drift tracking, and a flow-based phasing strategy.

### What it covers vs `/align-scan`

| Capability | `/align-scan` | `/ui-sweep` |
|---|---|---|
| Drift from a declared convention (wrappers, names, suppressions; tokens / i18n / a11y via the owner packs' detectors) | YES | YES for tokens and a11y (overlap + deeper) |
| Quantified coverage % per category | NO | YES (e.g., "73% color tokens, 62% component utilization") |
| Visual hierarchy analysis | NO | YES (per-page hierarchy score 0–100) |
| Cross-surface consistency (all list pages compared) | NO | YES |
| Visual baseline + drift screenshots | NO | YES |
| User-flow phasing (auth flow / checkout flow / etc.) | NO (phases by class) | YES |
| HTML visual report | NO (markdown) | YES |
| UI/UX-specific verbs (`consolidate-tokens`, `unify-component`, `normalize-hierarchy`, `wire-empty-state`) | NO | YES (12 specialist verbs) |

### Workflow — 4 commands

```
# Day 1 — set baseline + first sweep
/ui-sweep --baseline-only         # screenshots every page; no code change
/ui-sweep --first-run             # scans + plans + runs phase 1 (foundation: tokens + wrappers); HTML report

# Day 2+ — keep running until done
/ui-sweep                          # next pending phase (e.g., auth flow → checkout flow → dashboard)
/ui-sweep                          # ...
/ui-sweep                          # final cross-phase verification
```

The command figures out what step you're on automatically — just keep running `/ui-sweep`.

### Optional flags

- `--with-iterate` — after cleanup phase, dispatches `design-iterate` per page for visual polish (3 variants, you pick).
- `<phase>` — run a specific phase (e.g., `/ui-sweep 3`).
- `--scope=<path>` — restrict to a sub-tree.
- `--report-only` — re-generate HTML report from existing ledger; no scan.
- `--detector=<list>` — narrow detectors.

### Output

- `ai/ui-sweep/report-<date>.html` — interactive report: screenshots, hierarchy heatmaps, coverage dashboards, cross-surface matrix, top-10 worst surfaces, recommendations.
- `ai/ui-sweep/baseline/<iso>/*.png` — per-route screenshots at 360 / 768 / 1280 px.
- `ai/ui-sweep/ledger.md` — UI/UX-specific findings (separate from `ai/align/ledger.md`).

### Required project anchors

`_extracted-idioms.md` must declare:
- `§ Tokens` — design token system (colors, spacing, typography, radii, shadows).
- `§ Wrappers` — shared component inventory (the project's `AppButton`, `BaseDataTable`, etc.).
- `§ Surfaces` — prototypical examples per surface type (list-page, detail-page, form, modal).
- `§ Breakpoints` — responsive breakpoints (default: 360 / 768 / 1280).
- `§ Voice` (optional) — tone of voice guide for cross-page coherence detector.

If `§ Tokens` or `§ Wrappers` is missing → run `/setup-project --refine` first: it writes `§ Tokens` from the project's token source, and `§ Wrappers` from wrappers with three users or a row in `ai/declared-idioms.md`. A project with no token system → `/polish` introduces one first. `§ Surfaces`, `§ Breakpoints` and `§ Voice` have no setup writer; they are written by hand, and without them a detector degrades with a warning (breakpoints default to 360 / 768 / 1280).

### Pre-requisites

- `PROJECT_KIND` is `frontend-*`.
- Playwright MCP wired (for screenshots + DOM analysis).
- Mechanical CI green at HEAD.
- Working tree clean.

## `/ui-crawl` + `/ui-crawl-fix` — paired QA crawler + auto-fixer (v1.2+)

**`/ui-crawl` is the cross-route QA crawler; `/ui-sweep`'s sibling, not its replacement.** `/ui-sweep` is the deep specialist with HTML report + visual baselines + flow-based phasing; `/ui-crawl` is the fast machine-readable crawler — log in once, hit every route, screenshot at 3 breakpoints + dark + RTL, run axe-core, walk tabs / dialogs / dropdowns, capture console + network errors, output ranked findings JSON + MD.

### When to use which

| Scenario | Command |
|---|---|
| Pre-release sweep, recurring CI, post-token-change regression scan | `/ui-crawl` |
| Quarterly UI/UX cadence, baseline + drift, hierarchy / coverage metrics, HTML report | `/ui-sweep` |
| Mechanical findings to mass-fix at the wrapper level | `/ui-crawl-fix` after `/ui-crawl` |
| Single-area visual polish | `/enhance-ui <description>` |
| Read-only UX audit | `/design-review` |

### Workflow — paired DETECT → FIX → VERIFY loop

```
/ui-crawl --smoke                    # ~5 min triage — 1 route per module
/ui-crawl                            # full crawl across all routes (~30–60 min)
/ui-crawl-fix --safe-only --verify   # auto-fix mechanical findings; re-crawl to confirm
/ui-crawl --filter=<area>            # spot-check after manual fixes
```

### What `/ui-crawl-fix` auto-fixes (7 safe-list classes)

`button-name` (the accessible name from an existing i18n key, on icon-only buttons inside shared wrappers) · `label` (`for`/`id` wiring in `FormField`) · raw `<Dialog>` / `<Dropdown>` / `<MultiSelect>` in pages (swap to `<BaseModal>` / `<BaseDropdown>` / `<BaseMultiSelect>`) · `<v-html>` / `dangerouslySetInnerHTML` without sanitize wrapper · hardcoded `{ en: '', ar: '' }` translation refs · `<a target="_blank">` missing `rel="noopener noreferrer"` (through the declared link wrapper; none declared → `/security-fix`) · empty `catch {}` swallows. `--safe-only` auto-confirms only `button-name`, `label` and `noopener`; a pixel-changing class always asks.

### What `/ui-crawl-fix` does NOT auto-fix (human triage)

Broken dialog triggers · horizontal overflow at any breakpoint · page didn't load / uncaught JS error · heading hierarchy skip · network 5xx · `aria-required-parent` / `aria-required-children` mismatches · color values not rooted in tokens · **token-rooted `color-contrast`** — fixing it changes a design token's value, a visible change routed to `/polish lift-contrast` with a visual diff and a named human approval.

### Output

- `ai/audits/ui-crawl-inventory.json` — route manifest (routes + dialogs + dropdowns + tabs counts).
- `ai/audits/ui-crawl-findings.json` — full machine-readable findings.
- `ai/audits/ui-crawl-findings.md` — human triage report, ranked by severity.
- `ai/audits/ui-crawl-fix-log.md` — append-only log of auto-fix runs.
- `tests/crawl/.screenshots/` — 5+ per route.
- `tests/crawl/.report/` — Playwright HTML report.

### Pre-requisites

- `PROJECT_KIND` is `frontend-*` (or `mobile-web`).
- Dev server running at a known URL (default `http://localhost:3000`).
- Test account with broad permissions; credentials in `tests/crawl/.env` (gitignored).
- `_extracted-idioms.md` populated (selectors + wrapper inventory).
- `@playwright/test` + `@axe-core/playwright` (auto-installed if missing).
- Playwright project at `tests/crawl/` (`auth.setup.ts` + `ui-crawl.spec.ts` + `aggregate.ts` + `lib/`).

### Hard rules

- **No fixes during `/ui-crawl`.** It's read-only against the running app.
- **One finding-class = one commit** (inherited from `align-discipline.md`).
- **No new abstractions.** If a fix needs a wrapper that doesn't exist in `_extracted-idioms.md`, halt. The code has it → `/setup-project --refine` declares it; it does not → `/unify-surfaces` or `/add-component` builds it first.
- **Re-detect mandatory.** `--verify` re-crawls affected modules; gap-count parity (closed == in-count) is the gate.
- **Halt on regression.** New findings after a fix → revert the commit and surface.

## `/design-first` + `design-canvas` — design before code, on a canvas someone approves (v1.27+)

Every other artifact in the ui-ux pack ends in a **diff**. `/design-review` reports, `/redesign` and `/art-direct` gate on written prose, `design-iterate` and `visual-check` screenshot what already renders. None of that is something you send to a client, a designer or a founder and get *"yes, but move that"* back — and for a surface with **no code yet**, none of it applies at all. So the disagreement surfaced *after* the code was written, which is the expensive place for it.

Two artifacts close that gap.

### `design-canvas` (skill) — the deliverable

Drafts a surface, flow or feature as **artboards on one pan/zoom canvas**, before any product code exists. It writes **only** under `ai/design/canvas/` — never a component, a token file or a route. The canvas is an *input* to `/redesign` (which owns the rebuild) or `/art-direct` (which owns the language), never a substitute for either.

**It draws the states, not the screen.** An artboard exists per surface for **empty / loading / error / overflow**, and a happy-path-only set **halts**. Those states are where a design is actually decided, and they are exactly what a screenshot of a working app never shows, because nobody can reach them on demand. On an Arabic product, overflow is also where a 40%-longer translation breaks the layout.

**Two renderers, one authored fragment — authored to the weaker one.** The **static** canvas (a self-contained `canvas.html` that opens in any browser and survives being emailed) is the contract every adapter tool gets. Claude Code's bundled WYSIWYG canvas is an opportunistic upgrade: a precompiled payload **pinned to the CLI build**, which cannot be vendored into a project or shipped in the pack. So artboards are plain HTML body fragments — no holes, no tweaks, no logic class — and one that needs the rich runtime to look right is a **defect**, invisible to every other tool and to the person who was sent the link.

Halts that came from how this actually fails: an unresolved `var()` or utility class (the frame carries none of the app's cascade, so it paints as nothing — silently, with no error, and the viewer blames the design); values rounded to a 4/8 grid instead of lifted, which is what makes an artboard read as *an* app rather than *this* one; token chains resolved one hop and left pointing at another `var()`; the look recreated from training-data memory rather than the repo's source; LTR artboards for an RTL product; and presenting the canvas as the change.

An **encodability table** per surface keeps it buildable: a "new work" column empty on every row is a restyle wearing a redesign's clothes; one that is new on every row is a fantasy.

### `/design-first <scope>` (command) — the front door

The map in `ui-sweep.md` is correct and complete, and says plainly that choosing is usually a question about your own **intent**, not about the commands. Someone who does not already hold it picks by keyword, lands on `/enhance-ui` when they wanted a redesign, and gets a tidier version of the layout they were trying to throw away.

`/design-first` writes **nothing** — not code, not artboards, not tokens. It resolves which path the ask belongs to and dispatches with the canvas gate on. Its whole substance is **one question and one test**, which look alike and are opposite in kind:

| | The question (`$SOURCE`) | The test (language-or-composition) |
|---|---|---|
| Kind | a **permission** | a **diagnosis** |
| Who holds it | whoever owns the product | the evidence — a render and a token source |
| Can the user answer it? | **only** they can | no; it is the *output* of looking |
| So | asking is respecting authority | asking is offloading your work onto them |

The question — *does this surface stay inside our design system, or leave it?* — is **always asked**; inferring it for an in-repo surface HALTs. The test — *is the fault this page's composition or the app's visual language?* — is **always run and never asked**, per `redesign.md § Phase 1`. A run that asks it has failed at its one job.

**Seven routing rows, every one ending on a canvas:**

| `$SOURCE` | State of the surface | Route |
|---|---|---|
| `system` | exists; test says **composition** | `/redesign <scope> --canvas` |
| `system` | exists; test says **language** | `/art-direct <scope> --canvas` |
| `system` | no code yet | `design-canvas` directly, then `/redesign --from-canvas` |
| `independent` | a reference was given | `/clone-design <ref>` |
| `independent` | "show me what's out there" | `references/design-system-catalog.md` → `/clone-design` |
| `independent` | invent it | `/art-direct <scope> --reimagine --canvas` |
| either | the ask is to **impress** ("premium", "award-level", "make it beautiful") | `/art-direct <scope> --studio` — overrides the test's verdict (v1.34+) |

Flags: `--source=system|independent` · `--no-canvas` · `--plan`.

**Deliberately not named `/design`** — Claude Code ships its own bundled `design` skill, and a command installed at that name would contend with it for one invocation. The repo's builtins list covers Claude Code's *slash commands* and cannot see a skill, so this is a collision no linter here would have caught.

### The two flags this added to existing commands

- **`/redesign --canvas`** — draw the Phase-4 proposal before gating on it. The prose sections stay: they carry the diagnosis, the parity map and the rationale, none of which a picture can state. The canvas replaces the *imagining*, not the argument.
- **`/redesign --from-canvas=<path>`** — an approved canvas *is* the spec. New **Phase 4.5** stands between it and the build with three halts: **provenance** (`$SOURCE` must be `system`), **scope match**, and **encodability reconciliation** against the system *as it stands now*, since the canvas may predate token changes. The gate does not re-run; everything else Phase 4 owes still does.
- **`/art-direct --canvas`** — show the three directions as artboards rather than paragraphs, deliberately at **wireframe** fidelity: structure is what is being chosen, and a hi-fi render invites picking on paint — the one axis `direction-vocabulary.md` excludes from the divergence check.

**The contradiction this surfaced, and its resolution.** An `/art-direct` direction is an `independent` canvas *by construction* — that is what inventing a language means — and `/redesign`'s provenance check refuses `independent` canvases outright. Both rules are correct, and the existing build chain already resolves it: step 1 codifies the direction into the tokens **and** the idioms oracle, and from that commit the new language **is** the system. A canvas re-drawn at `$SOURCE=system` after codification is a valid `--from-canvas` input; one drawn before it is not. **Re-draw, never re-label** — editing a manifest to say `system` fakes the provenance check instead of satisfying it, and lands off-system code under a passing gate.

### `references/design-system-catalog.md` — adopt rather than invent

Eight published design systems a project can **adopt** as a starting point. It sits beside `direction-vocabulary.md`'s explicit refusal to be a style catalogue because adopting a documented system and shopping for a look are **different acts**: the borrowed-skin diagnosis applies to a run *claiming invention*, and adoption claims none. Consulted when choosing what to adopt, **never** to fill `/art-direct`'s three directions — `creative-director`'s divergence check catches that misuse.

Every row carries its honest cost. These systems are **recognizable** — adopting one means the product reads as built on it until substantially restyled, and if being unmistakably yours is the goal, `/art-direct --reimagine` is the right path and this is the wrong one. Licences differ **per asset** (a permissive component library shipping a proprietary typeface is the common shape) and must be checked at the source, today. And every row is **LTR-first**: the Arabic / RTL budget — logical properties throughout, mirrored icons, a typeface that actually carries Arabic, a type scale re-checked at Arabic's longer strings — is named as the most underestimated cost on the page.

## `/redesign` — from-scratch page rework with approval gate (v1.3+)

`/redesign <description-or-path>` is the pack's only **from-scratch** command. `/enhance-ui` and `/polish` preserve a page's structure and tighten it; `/redesign` is allowed to throw the current layout away, rethink the information architecture and user flow, and produce a genuinely new design — like handing the page to a UX designer. The one hard constraint: the new design **must speak the app's existing visual language** (same tokens, components, spacing/type scale, locale + text-direction). A redesign that introduces a foreign look is a failed run.

**Method-driven, not taste-driven.** Quality is anchored to an **11-lens Design-principles rubric** — information architecture, visual hierarchy, layout & rhythm, cognitive load & flow, states-as-first-class, consistency, accessibility-by-design, mobile-first responsive, locale & direction, purposeful motion, content & micro-copy. The run **diagnoses** the current page against the rubric (cited failures), **designs** the proposal to satisfy it, **self-critiques** the draft against it before the gate, and **scores** the rendered result against it (Phase 6) — and must *measurably beat the diagnosis* on every lens it targeted. "Looks nicer" is not a passing bar.

### When `/redesign` vs the refinement commands

| Want | Command |
|---|---|
| Rethink a page whose layout / UX is genuinely wrong | `/redesign` |
| Add finish (states, rhythm, hierarchy, variants), structure preserved | `/enhance-ui` · `/polish` |
| Hardcoded value → token, or a11y drift → existing rule | `/align` |
| A brand-new page that doesn't exist yet | `/add-feature` |

### The flow (7 phases, one hard gate)

1. **Understand** — intent gate (route tidy/enforce/new-page intents elsewhere); locate the page, its data sources, every interactive element + state.
2. **Organize** — extract system → inventory current page → draft proposal → **(gate)** → build → verify.
3. **Retrieve** — `design-system-architect` extracts tokens / component library / locale + RTL setup from `_extracted-idioms.md` (the design-system oracle).
4. **Generate** — **diagnose** the current page against the rubric → **design** to fix it → **self-critique** the draft → present a **structured proposal** (diagnosis → the screen's one job → direction & rationale → new layout/IA with action ranking → component map → full state inventory → mobile-first responsive plan → a11y + locale/RTL plan → old→new parity map → risks + one alternative if the space forks; `ux-reviewer`-driven). **GATE: no code until the user approves.** After approval, rebuild with design-system primitives, finish with the `ui-design-sweep` closure verbs; optionally dispatch `design-iterate` for screenshotted visual variants of the approved structure.
5. **Update** — `ai/status.md` Recent Changes; ADR if it sets a new layout pattern or adds a shared token/component.
6. **Validate** — **rendered, not asserted**: screenshot the rebuilt surface at each breakpoint × theme mode × locale; verify feature parity, system conformance (`design-token-audit`), a11y (`a11y-quick-check`), RTL; emit a **design-quality scorecard** against each rubric lens that must beat the Phase-4 diagnosis. No screenshot harness → claims marked `SKIPPED`, never faked.
7. **Improve** — promote a reusable layout to `ai/patterns/`; land any new token/component in the design system.

### Hard rules

- **If structure didn't change, it wasn't a redesign** — that's `/enhance-ui`. Don't ship a restyle as a redesign.
- **Never skip the approval gate** and build a guess.
- **No feature or state dropped silently** — every old capability survives or is explicitly approved for removal.
- **No off-system colors / fonts / spacing** — extract or add a token (to the system, not inline).
- **Never break RTL / locale**; never print a verification checkmark the run didn't render.
- **Rollback is `git`** — starts from a clean tree, lands as discrete commits.

### Pre-requisites

- `PROJECT_KIND` is `frontend-*` / `mobile-*` (backend/data-only → HALT with a redirect to the frontend repo).
- Working tree clean; `_extracted-idioms.md` populated; Playwright MCP (or project screenshot harness) wired for Phase 6.

## `/art-direct` — invent the visual direction (v1.5+)

`/art-direct <scope>` is the one command **upstream** of everything else in the pack. Every other UI command works *within* a visual language someone already chose — `/align` enforces it, `/polish` and `/enhance-ui` finish inside it, `/redesign` rebuilds a page inside it (and is explicitly forbidden to invent a new one — `redesign.md:64`), `design-system-architect` codifies a decided one into tokens. `/art-direct` is the one that **decides and invents the language itself** — concept, original layouts/shapes, type/colour/motion personality, signature moments — derived from the product's **goals**, not extracted from the existing system. It is the answer to "what should this *feel* like, and what would make it ownable?" — the question before tokens, pages, and polish.

It is driven by the **`creative-director`** agent (the pack's creative high-ground, above `design-system-architect` which codifies and `ux-reviewer` which audits the floor) and resolves the creative-vs-disciplined tension with **mechanical gates, not vibes**: a concept that must *fail* the logo-swap test to count; three directions forced apart by a divergence check (color-ramp-swap + ≥2 structural axes); an Encodability Table so every signature move is buildable; computed-AA contrast; and an escalate-or-route rule so it never re-audits the 16-axis usability floor (`ui-principles.md` § Axis catalog). Originality is the ceiling; usability is the floor. After **one** approval (or `--yes` to skip it) it does not stop at the design — it **builds** the chosen direction, auto-running `design-system-architect` → `/redesign` → `/polish` to finished, committed screens (`--plan` stops at the design).

### When `/art-direct` vs the within-system commands

| Want | Command |
|---|---|
| Decide / invent the visual language itself, from product goals | `/art-direct` |
| Rebuild ONE page's layout/UX inside the existing language | `/redesign` |
| Codify an already-decided direction into tokens/primitives | `design-system-architect` (agent) |
| Add finish (states, rhythm, hierarchy, variants), structure preserved | `/enhance-ui` · `/polish` |
| Enforce hardcoded value → token, a11y drift → existing rule | `/align` |

### Two modes
- **`--evolve` (default)** — the existing visual world is the canon to honour and amplify. Infer the product's *implicit* concept, name where it is timid/generic/off its own concept (cited redlines dominate), and raise the ceiling without breaking recognizability. Output centers on a **Direction Delta** (current → proposed per token/primitive) and the build is low-churn.
- **`--reimagine`** — greenfield. Read GOALS (`ai/project-goals.md`) + PERSONAS (`ai/users-and-personas.md`), derive a NEW concept from first principles; the three directions are independent visual worlds. The existing system is input/reference only, plus a **mandatory migration/rollout cost** under Risks. Jobs-to-be-done are non-negotiable in both modes — `reimagine` may throw away the LOOK, never the JOBS.

### The flow (7 phases, one hard gate)

1. **Frame** — parse `<scope>` + mode; intent-gate (route enforce/tidy/page-rebuild intents to `/align`·`/enhance-ui`·`/polish`·`/redesign`); read goals + personas from the correct oracles (cite-or-halt; `reimagine` HALTs if unreadable).
2. **Diagnose (redline pass)** — read the current surfaces; tag each failure with a diagnosis label pinned to `<path:line>` or a named reference; run the wired hand-wave grep; **escalate** each to the aesthetic verdict or **route** pure usability findings to `ux-reviewer` / `/redesign`; cluster by severity.
3. **Diverge** — generate exactly THREE directions, each curing a different redline cluster AND at a non-adjacent point on a per-product tension axis; each a full mini-brief; enforce the mechanical divergence check.
4. **Decide (render + gate)** — validate against content-truth (longest/translated string, dense, empty, RTL) + the usability floor (eliminate floor failures); render candidates via `design-iterate` or mark `SKIPPED`; score the three on the Direction rubric; recommend ONE with its named sacrifice + live alternative; build the Encodability Table — then **GATE: approve / adjust / pick alternative.** Nothing *builds* without approval. `--yes` auto-approves the recommendation; `--plan` writes the brief to `.claude/plans/` and stops here (design-only).
5. **Codify (build)** — on approval (or under `--yes`), **run** `design-system-architect` to turn the decided aesthetic into governed token/primitive layers (commits).
6. **Build** — **run** `/redesign` on each key surface in scope with its per-page **proposal gate relaxed** (the direction is approved once, so each surface lands as a reviewable commit instead of a per-page proposal prompt), rebuilding each *within the now-codified language*, rendered to verify, one commit per surface; the **keep / move / drop** parity call still surfaces (a feature is never dropped silently; `--yes` defaults it to keep). `ux-reviewer` (which `/redesign` composes, and which drives its page-level IA/flow rethink) confirms the usability floor there.
7. **Finish + report** — **run** `/polish` to finish the rebuilt surfaces; emit the built-result summary + the `Not validated: / Risks: / Revert:` footer. The full brief lives in `.claude/artifacts/art-direct/<iso>/brief.md`.

### Hard rules
- **Concept-first** — no visual proposal without a one-sentence concept that *fails* the logo-swap test; a concept you can't state is decoration.
- **Cite-or-halt** via the wired `hand-wave-grep.md`; every redline carries a `<path:line>` or a named reference, or it is deleted.
- **Rendered, not asserted** — contrast is COMPUTED; unrendered visual claims are `SKIPPED`, never faked.
- **Encodable or owned** — every signature move is an Encodability row or a flagged rendered art-directed exception.
- **The floor is delegated, never re-owned** — no 17th usability axis; floor findings on the existing design route to `ux-reviewer`.
- **No averaging** — commit to one direction with its honest sacrifice; the other two stay as real alternatives.
- **Design then build** — `/art-direct` gates once on the direction (`--yes` skips it; `--plan` stops at it), then **auto-runs** `design-system-architect` → `/redesign` → `/polish` to committed screens; `git` is the rollback.

### Pre-requisites
- `PROJECT_KIND` is `frontend-*` / `mobile-*` (backend/data-only → HALT with a redirect to the frontend repo).
- Goals (`ai/project-goals.md`) + personas (`ai/users-and-personas.md`) readable — mandatory in `--reimagine`. `_extracted-idioms.md` populated. **Working tree clean** — the build lands one commit per surface and `git` is the rollback (relaxed under `--plan`, which is design-only). Playwright MCP wired so `/redesign` can render each rebuilt surface (else visual claims marked `SKIPPED`).

### New project (greenfield): scaffold → art-direct → build

`/art-direct` is also how you design a **new** project's identity — but run it *after* the scaffold, not on an empty folder (it needs surfaces to critique + the goals/personas oracles, which the scaffold creates):

```
/refine-prompt "<idea>" → /scaffold-project   working app + a STARTER design system
  → /art-direct --reimagine                   invent the REAL identity from goals → ONE approval
     → design-system-architect → /redesign → /polish    (/art-direct auto-runs this to build it)
  → features (/add-feature …)                 new pages inherit the now-real design system
```

`/scaffold-project` ships a sensible *default* design system, so this step is optional — reach for it when you want an ownable identity instead of the defaults. Full walkthrough: [`docs/FEATURE-LIFECYCLE.md` § Scenario A → "Designing the visual identity"](FEATURE-LIFECYCLE.md#scenario-a--new-project-greenfield).

## `/add-theme-variant` — add a new theme to a multi-theme app (v1.17+)

`/add-theme-variant <name>` is the pack's command for **multi-theme** apps — a project with a `themes/<name>/` slot system (parallel component/layout/style/config sets, resolved at runtime). It is **not** for single-theme projects (those are redirected to `/art-direct` for a new visual direction, or `/redesign` for a page rework).

**Design modes set the ceiling — this is the "my new theme barely changed" gotcha (v1.23+).** Default and `--skin` are **RE-SKINS**: they mirror the base theme's layout + component set and retune only the tokens (colors / type / radii / elevation), so the result reads modern but stays the *same composition* — same sections, same order, same layout. They will NOT produce a new look-direction. **`--reimagine` is the only mode that produces a genuinely new direction:** it routes the direction through `/art-direct` (invent a language) and re-composes each surface via `/redesign` (new layout, reordered / added section types), inheriting their **hard gates** — the new theme must *beat the base* (rendered side-by-side, win on hierarchy · modern · distinctiveness · craft · appeal), *re-compose* (IA/order/archetype must differ — a mirror-with-new-tokens fails), and carry one *named loud move*, or it HALTs. Because a new theme is additive, `--reimagine` may **add** new section types the base never had; **parity is FEATURE parity (no capability dropped), NOT layout parity** — so re-composing and adding never fail parity, only *dropping* a base capability does. If the ask is a new/bold look but `--reimagine` wasn't passed, the Frame step recommends it rather than silently shipping a recolor.

**The top invariant is ADDITIVE — never replace.** It creates a NEW theme slot and **never** edits an existing theme (`themes/default/`, etc.) or the shared, cross-theme layer (pages / composables / stores / services / root components that all themes share). Removing or replacing an existing theme is out of scope.

It builds the new theme along **four gated aspects** (executed by the `theme-specialist` agent, which is both builder and parity-auditor):

| Aspect | Gate |
|---|---|
| **Additive** | `git diff --name-only` since the pre-run HEAD must show only new paths under the new theme's dir (plus, at most, one append-only registration). Any edit to an existing theme or the shared layer HALTs. |
| **Architecture** | The new slot parallels the default's structure; theme resolution actually resolves the new theme (the project's mechanism — glob auto-discovery / whitelist / resolver — is detected, not assumed); SSR-safe and RTL-correct per the project's own rules. |
| **Parity (hard)** | The new theme is diffed item-by-item against a manifest of everything the default theme provides — components + icons + rendered states (loading / empty / error) + layouts. Counts must match; a single missing item is `INCOMPLETE`, not silent (a missing theme component typically falls back to the default theme's — often off-language / off-brand — so gaps are invisible bugs). Intentional default-only items need an explicit keep/move/drop record. |
| **Performance** | The new theme's components follow the project's own performance conventions (LCP image strategy, above-the-fold handling, code-splitting, bundle budget, hydration discipline); a perf-check gate runs on the new theme's key routes on mobile and HALTs on a budget breach. |

Plus a **visual gate** — rendered across the project's key surfaces × every locale (including RTL) × mobile + desktop, in the new theme.

**Design modes**: default builds a cohesive modern token system for the new theme; `--reimagine` hands the new slot's visual direction to `/art-direct` (scoped to the new slot only); `--skin` is a lighter modern token refresh over the default's structure. `--plan` stops at the plan. All modes design **only** the new theme's own components — never the existing themes.

Executed by `theme-specialist`. Frontend / mobile only, multi-theme architectures only.

## `/clone-design` — clone an external design reference into static HTML/CSS (v1.18+)

`/clone-design <url-or-image> [<out-dir>]` is the pack's command for reproducing an **external** design — a live URL (`https://…/`) or a screenshot — as a folder of self-contained, framework-neutral HTML/CSS you own. It is the one ui-ux command whose source of truth is **outside the repo**: where `/redesign` rebuilds a page in the app's *existing* language and `/art-direct` *invents* one from product goals, `/clone-design` reproduces the language of a reference and measures success as **fidelity to that reference, from pixels**. It is also the only ui-ux command that is **project-optional and stack-agnostic** — Stage 1 writes plain HTML/CSS into a folder and needs no framework, no `_extracted-idioms.md`, not even a repo, so it does **not** HALT on a backend/empty repo.

**Two stages — the command owns only the first.** This split is the design, not an implementation detail: fidelity is measurable and framework-independent, so it is nailed once in plain HTML before any port.

- **Stage 1 — capture → build → verify (always).** Ingest the reference (URL → Playwright: computed styles + DOM + screenshots at 3 breakpoints = **measured** signal; image → vision extraction = **inferred** signal, flagged as lower-confidence), extract a real token system + a named section inventory, build a folder (`tokens.css`, `sections/*.html` each rendered once, one `<page>.html` per template composing sections, a `design-system.html` pane, an `index.html` gallery), then render each built page and **perceptually diff it against the reference**, looping until it clears the fidelity bar.
- **Stage 2 — adopt (delegated, only under `--adopt`).** Land the verified clone in a target, **reusing existing commands** — `=tokens` → `/add-theme-variant` (extracted tokens as the new slot's direction); `=pages` → `/redesign` per surface with the clone as the reference; `=theme:shopify`/`=theme:wordpress` → emit platform templates from the section library; `=project` → scaffold from the clone. Default (no `--adopt`) stops at the folder.

It builds along **four gates**:

| Gate | Enforcement |
|---|---|
| **Capture** | The reference must actually render — real screenshots + a non-empty extraction. A blocked bot-wall / login / consent-gate / blank SSR shell HALTs (`CAPTURE BLOCKED`), never a clone built from an error page; no Playwright harness + a URL ref + no screenshots also HALTs (never guess a URL's design unseen). |
| **Fidelity (hard)** | Per-page perceptual diff ≥ `--fidelity` (default 90), cross-checked on color ΔE / type / spacing / layout, verified **from the render**. Loops (fix worst region → re-render → re-diff) up to `--max-refine` (default 3); still below bar → `INCOMPLETE` with the worst region named, never a faked ✓. A page graded from the HTML instead of the screenshot is invalid. |
| **Self-contained (hard)** | Each built page opens **offline** with no layout-blocking external request (fonts self-hosted / matched, images placeholdered at the right box, all CSS local). A clone that only renders against the live origin's CDN fails. |
| **Brand-safety (hard)** | Reproduce the design **language**, placeholder the brand **identity** — logo → `[LOGO]`, brand/product names → a neutral placeholder, marketing copy → generic, photography → labelled placeholders. A leaked verbatim brand string / hotlinked logo is flagged and replaced. A deceptive 1:1 counterfeit of a real brand's live site is out of scope. |

**Flags**: `--pages=<list>` / `--all-routes` (page-set scope; default is the primary set — home + one representative per detected template family), `--sections-only` (tokens + section library, skip page assembly), `--fidelity=<0-100>`, `--max-refine=<n>`, `--adopt=<tokens|pages|theme:<platform>|project>`, `--plan` (write the capture plan + exit before building). Reuses `visual-check`'s Playwright capture/render harness (inheriting its authenticated / blocked-render contract for the Capture gate) and `design-system-architect` for adopted-into-project token codification. Sibling to `/art-direct` (the command for when there is **no** external reference and the language must be invented from goals).

## `/grab-site` — faithfully mirror a live website (v1.19+)

`/grab-site <url> [<out-dir>]` **faithfully mirrors a live website** into a folder of static HTML/CSS that looks like the **original** — real HTML + real CSS + real images + real fonts, one page per **template family**, every remote reference rewritten to a local path so the folder opens offline. It is the **grab** counterpart to `/clone-design`: where `/clone-design` extracts a brand-neutral design *system* and **placeholders** the identity (logo → `[LOGO]`, photos → grey boxes — which is why pointing it at a real storefront yields a wireframe), `/grab-site` keeps the **real assets** so the result *is* the site's look. Use it when the answer to "what do you want?" is **"the same design as this site."**

**"All pages" = one page per TEMPLATE FAMILY**, not every URL. A storefront's thousands of product/collection URLs share a handful of templates (home / collection / product / cart / search / page / article); the command auto-discovers one representative of each from the homepage's links (or takes an explicit `--pages` list) and grabs those.

**It executes, it does not describe.** The mechanism is a **bundled stdlib-Python mirror script** (no `pip` / `wget` / `httrack` — only `python3`), materialized to `.claude/scripts/grab-site.py` and run: fetch with a real browser User-Agent → auto-discover the template pages → for each, download the HTML, every `<link>` CSS (recursing `@import` + `url()` for fonts and background images), every `<img>` `src`/`data-src`/`srcset` image, and `background-image:url()` → rewrite every remote reference to a local `assets/…` path and copy lazy `data-src` into `src` so images render without JS → write `<template>.html` per page + `_gallery.html`.

**Four gates**: **Capture** (a non-200 / bot wall / blank shell = `CAPTURE FAILED` HALT — never mirror an error page), **Asset-localization** (the primary page's real CSS **and** its `<img src>` images must resolve to local `assets/`, else it is not a mirror), **Offline-open** (pages render standalone; residual remote background/`srcset` variants are reported, not hidden), **Template-coverage** (one page per discovered family, missing families named).

**Honest limits, stated up front** (the nature of a static grab, not failures): JS interactions (sliders, add-to-cart, live search, mega-menu) are **not live** — it is a faithful *visual* copy; and the mirror carries the source site's **real content/images** — legitimate as a starting scaffold or reference, but **swap in your own brand/products before shipping.** `/grab-site` does not exist to pass a site off as its original owner (out of scope). **Flags**: `--pages=/a,/b`, `--max-assets=<N>` (runaway/size guard, default 600), `--plan`. **Stack-agnostic and project-optional** — writes plain HTML/CSS into a folder, needs only `python3`, does not HALT on a backend/empty repo. Sibling to `/clone-design`.

## Memory system

**Two owners, and the distinction matters.** Layers 1-3 below belong to the **host** (Claude Code
itself) — they live under `~/.claude/`, they are per-user and per-machine, and Refract neither
writes nor indexes them. Layer 4 is **Refract's own** project memory: the `ai/` tree, tracked in
the repo, shared with the team, written by the Phase-6 learning loop, and the only layer `/recall`
searches.

Layers 1-3, each per-project (host-owned):

### 1. CLAUDE.md (loaded into every conversation)

- Project root: `<project>/CLAUDE.md`
- Subtree-scoped: `<project>/some/dir/CLAUDE.md` (loaded when working in that subtree)
- Global: `~/.claude/CLAUDE.md` (loaded everywhere)

Static text. You edit; Claude reads. Best for "always remember X about this project" rules.

### 2. Auto-memory (file-based, per-project)

Path: `~/.claude/projects/<encoded-project-path>/memory/`

Encoded path = absolute project path with slashes replaced by dashes. Example:
- `<absolute-project-path>` (e.g. `/Users/<you>/projects/<your-app>`) →
- `~/.claude/projects/<encoded-project-path>/memory/` (slashes → dashes)

Each memory is a `.md` file with frontmatter (`name`, `description`, `type`) plus an entry in `MEMORY.md` (the index). Different projects = different memories.

Types of memory:
- `user` — your role, preferences, knowledge
- `feedback` — corrections + validated approaches
- `project` — ongoing work, deadlines, constraints
- `reference` — pointers to external systems (Linear, Slack, dashboards)

### 3. Conversation history (per-project)

`~/.claude/sessions/` and `~/.claude/projects/<hash>/`. Used for `/resume` and `/continue`. Every
session is stored verbatim as JSONL. Refract does **not** copy any of it into the repo: a hook
write is not an Edit, so `secret-scan.sh` never sees what a hook writes, and a transcript can
carry pasted credentials and customer data. The Stop hook records the `session_id` and
`transcript_path` as *pointers* at this store and nothing else.

### 4. Project memory — the `ai/` tree (Refract's own)

Tracked in the repo, shared with the team, and portable across drivers. Written by
`/learn-from-task` into the eight append-only `ai/dynamic/` sinks plus `ai/failures/_index.md`
(the canonical set is defined once, in `templates/snippets/learning-sink.md`), then promoted by
`knowledge-curator` at threshold into `ai/decisions/` · `ai/patterns/` · `ai/conventions.md` ·
`.claude/rules/`. `templates/phases/phase-6-learn.md` is the full contract, including the
promotion thresholds and the budgets (`ai/` ≤ 50 files, each ≤ 300 lines — *"budgets are NOT
advisory"*).

Capture was never the missing half; **recall** was. Until learning pack v1.4.0 the only ways back
into that tree were `session-start.sh`'s `tail -10` and grepping by hand, which is why
`ai/failures/_index.md` — an append-only don't-retry catalog whose entire value lands at the
moment someone is about to retry the failed approach — was effectively write-only.

**`/recall <query>`** closes that. It runs the same stdlib BM25 engine that indexes the pack
corpus (`scripts/pack-search.py --catalog=memory`) over the `ai/` tree and returns ranked
**pointers** (`path:line`) into the sinks, the failure catalog, ADRs, patterns, runbooks,
directive bullets in `conventions.md`, and the `ai/audits/**` archives. Flags: `--kind`,
`--owner`, `--since`, `--limit` (hard cap 25), `--format=text|json|paths`.

- **No new store.** It adds no sink, no file format, and no second place to write. The index is a
  derived cache at `.claude/_memory-index.json` — gitignored, fingerprinted on size + mtime,
  never committed.
- **Project-scoped, always.** A lesson learned in project A stays in project A. There is no
  cross-project index; per-user memory is layer 2's job, and it belongs to the host.
- **Automatic recall is opt-in.** `.claude/hooks/recall-inject.sh` (UserPromptSubmit) runs the
  same search against your prompt and injects the top 3 pointers as context, so the failure
  catalog surfaces itself *before* the approach is retried. It is inert until
  `touch .claude/.recall`. Context-only, never blocks, always exits 0, deduped per row per
  session, silent no-op without `jq` or `python3`.
- **Honest limits.** BM25 is lexical, so a query phrased in words the memory does not use will
  miss. A row is an address, not an answer. Recall does not improve *capture* — only
  `/learn-from-task` writes memory, and that stays human-dispatched. An empty corpus is reported
  as empty rather than back-filled from anywhere else. And there is **no measured claim** that
  recall improves outcomes: earning one means seeding `/eval` cases whose `guards:` cite memory
  rows and comparing `ai/evals/_scorecard.md` runs with the hook on and off — until then,
  UNKNOWN. Full detail: [`docs/RETRIEVAL.md § Second corpus — project memory`](RETRIEVAL.md).

---

## Validator scripts

All under `scripts/` in this repo, symlinked into `~/.claude/scripts/`:

| Script | What it checks |
|---|---|
| `audit-setup.sh` | Phase 5 audit for `/setup-project` runs. TBDs filled, pack coverage, anchoring, adapter coverage. `--read-only` runs the whole audit without writing into the target. |
| `validate-migration-artifacts.sh` | Per-feature migration artifacts: contract sections, parity tests, audit provenance, V2-structure conformance, gap-count parity, hand-wave detection. |
| `validate-align-artifacts.sh` | **`/align` gate** — mechanical per-row checks: evidence-resolves, no-handwaves, al-class, oracle-cited, closure-verb-vocab, no-new-symbols, structural-net-lines-non-positive, scope-boundary, proof-class, vc-approval, owner-routed, side-state, functional-adds-cite-idiom, oracle-unmodified, scope-code-smells (legacy rows: security-tier-minimum, perf-baseline, security-assertion); plus run-level scan-report-evidence (all 34 AL rows), progress↔ledger reconciliation, and actionable-next-steps. The run checks (line-level scope, re-detect zero, one way per pattern, test lock, names, round-trip, ratchet, non-vacuous) are `find-and-align`'s `align-sweep-gate.py`; ledger completeness, mechanical + boot and the zero-diff evidence stay agent-side. |
| `validate-optimize-artifacts.sh` | **`/optimize` gate** — Phase 0 (`ai/optimize/_architecture-decisions.md`): four non-empty evidence blocks, detector `Modules scanned ≥ 1`, each `### F-A-*` cites `<path:line>`, hand-wave grep, `.claude/_extracted-idioms.md` present (`--strict`: oracle referenced). **Ledger** (`ai/optimize/ledger.md`): fenced YAML `id:` rows; terminal rows `gaps_in == gaps_closed`; structural-class net-lines vs `--phase-base..HEAD` (warn if git/base missing); functional-style net-positive rows should cite idioms in `ai/optimize/findings/<id>.md`. Optional scan of `ai/optimize/findings/*.md` for hand-waves. |
| `validate-refactor-artifacts.sh` | **`/refactor` gate** — **Ledger** (`ai/refactor/ledger.md`): fenced YAML `id:` rows; `closure_verb` must be one of the 10 `refactoring-sweep` verbs; terminal rows `gaps_in == gaps_closed`; class `refactoring` net-lines vs `--phase-base..HEAD` (warn if git/base missing). Optional scan of `ai/refactor/findings/*.md` for hand-waves. `--self-test` smoke test (writes under `tmp/`). See [`templates/tool-adapters/_refactor-pack-coverage.md`](../templates/tool-adapters/_refactor-pack-coverage.md). |
| `validate-polish-artifacts.sh` | Per-surface artifacts for `/polish`: stack-conditional checks (frontend visual hierarchy / backend API consistency / data schema consistency / mobile platform conventions), no hand-waves, evidence-resolves. **Frontend-only**: `check_frontend_verb_vocabulary` rejects any `closure_verb:` outside the closed 19-verb `ui-design-sweep` set (mirrors how `validate-refactor-artifacts.sh` enforces refactoring-sweep's 10 verbs). |
| `migration-detect-existing.sh` | Phase 1 of `/port-feature`: detects whether V2 already implements a feature (none / partial / full). `--no-write` runs it without writing into V2. |
| `migration-validate-paths.sh` | Phase 4 of `/port-feature`: validates planned file paths against V2 module shape. |
| `audit-adapter-coverage.sh` | Per-pack adapter coverage: every pack rule has equivalent translations in Cursor / OpenCode / Aider / etc. `--stdout` audits without writing into the target. |
| `audit-file-health.sh` | Heuristic risk scan: line count, hand-waves, MUSTs, phase-ladder count, inbound refs. Used to triage which files deserve attention. |
| `audit-stack-leakage.sh` | **Template pack hygiene** — scans `commands/` + universal/pack `templates/**` for single-stack-only wording; **FAIL** when diversity / `<TBD:...>` contract is violated; **WARN** on isolated tokens in pack-level files. Run from the repo root; wired into `audit-setup.sh` as C2f. |
| `audit-command-dry.sh` | **Command DRY** — scans `commands/*.md` + `templates/packs/*/commands/*.md`. **FAIL** if `\bSOLID\b` / SOLID expansions / `solid-violation` / `clean code` appear without a `core-discipline.md` link; **FAIL** if all 7 canonical Phase 3 path markers appear without `phase-3-always-reads.md`; **WARN** if a `## Mechanical halt — hand-wave grep` section lacks `hand-wave-grep.md`. Wired into `audit-setup.sh` as **C2g** (after C2f). |
| `validate-audit-artifacts.sh` | **`/audit` gate** — mirrors the `/optimize` validator's shape against `ai/audit/`: no hand-wave language in `plan.md`, every P0 cites a concrete scale failure mode, and (under `--strict`) every P0/P1/P2 finding cites `<file:line>`. |
| `validate-unify-surfaces-artifacts.sh` | **`/unify-surfaces` gate** — the per-category artifact set required by `commands/unify-surfaces.md`, read off `ai/unify-surfaces/progress.md`. One category with `--category=`, all of them with `--all`. |
| `validate-pack-consistency.sh` | **Pack-manifest gate** — per pack: the three sync files exist, `_version.json` parses, every `_topics` `fallback:` resolves *and names a strategy that can deliver something* (**check 3b**, below), every `_essentials` entry resolves, artifacts have topic entries, the current version is in the changelog, and **check 8b** holds every `_examples/` fallback to the source it abridges (below). |
| `delegate-relay.sh` | Not a validator — the `/delegate` mechanical half. Listed here because its refusals are the failure modes people meet: preflight, launch, watchdog, diff capture, structured JSON. `--list` prints the implementers actually on `PATH`. |
| `sync-to-global.sh` | Symlinks this repo's `commands/`, `templates/packs/migration/`, etc. into `~/.claude/`. Dry-run is the default; `--apply` writes, `--unlink` removes everything Refract owns. |
| `verify-sync.sh` | Detects drift between this repo and `~/.claude/` symlinks. |

### Auditing a target without writing to it

Every script above that takes a `<target-repo>` and produces a report used to sink that
report **inside the target**, so running one to *check* a project modified it — including
creating `.claude/` in a project that had none. That made "inspect this repo without
touching it" an operation that did not exist: on 2026-08-22 an agent verifying a fix
"against the real target, read-only" regenerated three reports inside the protected
project, because the verification *was* the write.

Each now takes a read-only mode, and `verify-global-scope.sh` **check [6]** fails any new
analysis script that sinks under `$TARGET` without one:

- `--stdout` (alias `--no-write`) — report to stdout, nothing created or modified under
  the target. Supported by `audit-anchoring.sh`, `audit-adapter-coverage.sh`,
  `study-existing.sh`, `pack-coverage-scan.sh`, `deep-codebase-scan.sh`,
  `refresh-extract-checklist.sh`, `detect-mcp.sh`.
- `--no-write` only, on `migration-detect-existing.sh` — its stdout carries the
  `none`/`partial`/`full` verdict token that callers read with `$(...)`, so the report may
  never be put there.
- `--read-only` on `audit-setup.sh` — routes its three sub-audits (C2k study, C2d
  anchoring, C2e adapter coverage) to a scratch dir. Same verdicts, no target writes.
- `--report=<path>` everywhere — redirect the report. The space form `--report <path>` is
  **refused**: in the scripts that take positional pack names it would parse as a pack and
  the report would land in the target anyway.

`deep-codebase-scan.sh` and `refresh-extract-checklist.sh` have a *second* write path — the
preserve branch re-stamps the `Target:` header of an already-filled report in place. Under
the read-only flags that re-stamp is reported (`header WOULD be re-stamped`) and skipped.

`apply-*.sh` is exempt by contract: writing the target is the job, and they are dry-run by
default with `--apply` to commit.

### Fallback strategy — `validate-pack-consistency.sh` check 3b

Check 3 asks whether a topic's `fallback:` **value resolves**. Check 3b asks whether the **strategy it names can deliver anything**, which is a different question and the one that kept going wrong.

Two values are legal: a path inside the pack, or the literal `stub-from-sections`, which [`templates/phases/phase-4.2-apply.md`](../templates/phases/phase-4.2-apply.md) defines — in the only sentence in the tree that defines it — as emitting "a sectioned stub from that topic's `sections:` list". Declare that sentinel with **no `sections:` key** and the list is empty, so the emitter emits an **empty file**, usually with a finished artifact of the same name sitting beside it on disk. Nothing downstream notices: the phase-4.0 depth floor measures the *pack source*, the phase-4.0 minimums count *files* (a 0-byte file counts as present), and phase-5's populate gate covers only the foundational `ai/` set. The size of an emitted pack artifact is measured nowhere else.

That defect recurred **five times** — `security`, `infrastructure`, `distributed-systems`, eight skill topics across `data-engineering` + `finops`, and finally `observability`'s four (855 finished lines the topics were refusing to deliver) — hand-repaired every time and gated none of them, which is why it kept coming back.

| Rule | Severity | Meaning |
|---|---|---|
| `STUB-NO-SECTIONS` | **FAIL, not ledgerable** | The sentinel with no **non-empty** `sections:` list — a missing key, a `sections: []` and a bare `sections:` with nothing under it are the same thing. It cannot emit anything, so there is no legitimate instance and nothing for a reader to decide. A ledger line claiming to suppress one WARNs and suppresses nothing. |
| `STUB-OVER-SOURCE` | **FAIL if new**, ledgered | The sentinel where a finished artifact of the same `kind:` and name already ships in the pack. This *is* a judgement call — a pack may prefer a neutral skeleton to a generic file — so it is ratcheted through [`templates/packs/_topics-strategy-baseline.md`](../templates/packs/_topics-strategy-baseline.md) with a mandatory `# reason`. |
| (check 3, sentinel arm) | **FAIL** | A `fallback:` that is neither a resolving path nor the exact literal `stub-from-sections`. A one-character typo used to read as a sentinel and pass silently, which is an undetectable *no* fallback. |

`--coverage-report` prints the ledger plus a per-pack greenfield coverage table. **Those percentages are reported and never gated.** Measured across the 23 packs the line ratio runs 48–100% with no gap in it, and it inverts against harm: `ai-engineering` is second-worst at 50% with *zero* zero-delivery topics (its gap is deliberate abridgement), while `observability` sat mid-table at 72% while four of its topics delivered an empty file. What *is* gated is the **count** of zero-delivery topics, per pack, in [`templates/packs/_greenfield-budget.md`](../templates/packs/_greenfield-budget.md) — a number that may not grow, regenerated with `--record-budget`, the same mechanism `check-rule-budget.sh` runs against `_rule-budget-baseline.txt`. That budget is what closes the third shape neither rule above catches: a sentinel that declares `sections:` and has **no** artifact of that name fires neither `STUB-NO-SECTIONS` nor `STUB-OVER-SOURCE`, so before the budget existed a pack could add unlimited zero-delivery topics and stay green. The count is padding-proof where the percentage is not — nothing you *add* lowers it — and its ceiling is per-pack granularity, so a repair plus a regression inside one pack nets to zero. `--record-strategy` regenerates the ledger, carrying existing reasons over verbatim and writing new entries *without* one, so a recorded entry suppresses nothing until a human writes its reason.

### Fallback integrity — `validate-pack-consistency.sh` check 8b

Only pack authors hit this one, and it is the newest hard FAIL in the tree.

`templates/packs/<pack>/_examples/<name>.md` is **not documentation**. It is the AUTHOR-mode fallback: `templates/phases/phase-4.2-apply.md § 4.2-AUTHOR`, step 2, copies it **verbatim** into a project's `.claude/` whenever extraction has no signal for that topic — the default for greenfield, for `--lightweight`, and for every `[EXTRACTION-WEAK]` track routed to COPY. Whatever the fallback says **is** the artifact the project receives. The motivating incident: a fabricated capacity figure was removed from a pack agent and the identical number survived in that agent's `_examples/` twin, which is the file projects actually get.

Check 8b compares every fallback against its source on the axes a text comparison can decide — 282 pairs today. It flags three shapes:

1. something the fallback **asserts that its source does not** (a framed magnitude, a dispatch target, a `model:` value, a body contradicting a self-declared literal copy);
2. something the source carries that the corpus keeps **≥85% of the time**, or a **safety signal** at any retention (a load-bearing section, the section order, a `> **Hard rule:` line, a halt block, a `## Premise`, an agent `TRIGGER` clause, an agent's **sibling / cross-pack boundary block**, or the **closing gate / verdict block** that decides whether the run may call itself done);
3. a fallback whose body **is** its source with nothing declaring it (`UNDECLARED-COPY`).

Rule names you will see in the failure line: `COPY-DRIFT` · `UNDECLARED-COPY` · `UNSOURCED-MAGNITUDE` · `DANGLING-DISPATCH` · `FRONTMATTER-LOSS` · `NOT-AN-ARTIFACT` · `SECTION-LOSS` · `SECTION-ORDER` · `SIGNAL-LOSS` · `BOUNDARY-LOSS` · `CLOSING-SIGNAL-LOSS` · `VERDICT-DEGRADED`.

The last three were armed together at **zero baseline lines**, then widened and re-measured. Read them with their coverage attached rather than as blanket protection: `CLOSING-SIGNAL-LOSS` and `VERDICT-DEGRADED` evaluate the **80 of 282 pairs (28%)** whose *source* carries a done-condition — the other 202 sources do not close on one, so there is nothing for a fallback to drop — and the hard-FAIL half of `BOUNDARY-LOSS` is scoped to the `agents` class, where 77 of 77 sources carry the block. Outside that class the same loss is real but the convention is not universal, so it is **counted and budgeted per pack** (51 findings across 12 packs today) in [`templates/packs/_greenfield-budget.md`](../templates/packs/_greenfield-budget.md) rather than baselined with 51 reasons nobody would read; `--fallback-report` lists every one. `CLOSING-SIGNAL-LOSS` earned its place from a measured incident: `ai-engineering/_examples/add-ai-feature.md` never gained the `## Ship gate` its source added, kept a `Status: COMPLETE` the source forbids in two places, and survived 13 commits / 44 days / a full minor release — *including the commit that armed check 8b*, which exited 0 over it and never named the file. It sat on that pack's only `_essentials.md` command, so it was what every greenfield AI project received.

**It is a ratchet, not a bare FAIL.** Fallbacks are deliberately abridged, so a "must match source" rule would flag hundreds, get muted, and be worse than no gate. Known-and-accepted violations are enumerated in [`templates/packs/_fallback-baseline.md`](../templates/packs/_fallback-baseline.md) and suppressed into one counted WARN; **anything not listed is a hard FAIL**. The backlog is **zero**, and that file is the authority on its own size — a claim the gate now checks rather than trusts: 8b parses the file's "The backlog is N lines" sentence and FAILs when it disagrees with the entries that parse, because that sentence and the check's own header comment both went stale the day the backlog emptied.

| What you see | What it means | What to do |
|---|---|---|
| `FAIL <pack>: _examples/<name>.md [<RULE>] <detail>` | New drift. Not baselined. | Re-cut the fallback. If it is genuinely correct as-is, add `<pack>/<name>  <RULE>  # <reason>` to the baseline. |
| `WARN … [<RULE>] no longer reproduces - drop its line` | You repaired the file and left its baseline row behind. | Delete the row. A stale entry cannot linger into a mute button. |
| `WARN baseline line ... carries no # reason - it suppresses nothing until it does` | The row suppresses nothing — the finding stays red. | Write the reason. It is mechanically enforced precisely because a line added to silence a finding nobody read is the failure this gate exists to prevent. |
| `WARN N known fallback defect(s) … suppressed` | The backlog, counted. `--fallback-report` lists it. | Nothing, unless N is growing. |

**What a green run does not prove.** (`CONTRIBUTING.md` § 5b carries the same list for authors.) Every rule compares text against text; none understands either file. A source that deletes a Hard-rules bullet, or flips a `MUST` to a `MUST NOT`, leaves no trace in the fallback and produces **zero findings** — the fallback goes on asserting the retracted rule and the gate stays green. A magnitude with no framing word and no claim-shaped unit is not caught either. Re-cutting a fallback after editing its source is still the author's obligation; treat green as a floor, not a certificate.

### Parallel orchestrators (close the gap for non-Claude tools)

The `/migrate`, `/align`, `/optimize`, `/polish`, `/security-audit`, `/perf-audit`, `/i18n-audit`, `/a11y-audit`, `/db-audit`, `/ui-sweep` commands all depend on **parallel sub-agent dispatch** (`/refactor` is targeted-only — no parallel orchestrator). — only Claude Code (and OpenCode) implement the primitive natively. For other headless-capable tools (Kimi / Aider / Codex), these orchestrator scripts fan out N parallel CLI processes, one per ledger row. Same discipline runs in each worker; coordination is via the ledger file with file locks.

| Script | Mirrors | Reads ledger |
|---|---|---|
| `parallel-fan-out.sh` | engine — generic xargs-based dispatcher (used by all wrappers below); pass **`--ledger=<path>`** so `flock` targets the correct pack ledger (default lock remains `ai/migration/ledger.md` when omitted) | n/a |
| `_parallel-tool-config.sh` | engine — tool→headless-invocation map (kimi / aider / opencode / codex / claude) | n/a |
| `migrate-parallel.sh` | `/migrate` | `ai/migration/ledger.md` |
| `align-parallel.sh` | `/align` | `ai/align/ledger.md` |
| `optimize-parallel.sh` | `/optimize` | `ai/optimize/ledger.md` |
| `polish-parallel.sh` | `/polish` | `ai/polish/ledger.md` |
| `audit-parallel.sh` | 6 pack-level audits via `--pack=<name>`: security, perf, i18n, a11y, db, ui-sweep | `ai/<pack>/ledger.md` |

**Workflow**: build the ledger once in Claude Code (`/migration-scan`, `/align-scan`, `/security-audit`, etc.), then run the parallel script with any tool to drive per-row execution:

```bash
# 4 simple-surface
~/.claude/scripts/migrate-parallel.sh   --tool=kimi --parallel=6
~/.claude/scripts/align-parallel.sh     --tool=kimi --parallel=6
~/.claude/scripts/optimize-parallel.sh  --tool=kimi --parallel=6
~/.claude/scripts/polish-parallel.sh    --tool=kimi --parallel=6

# 6 pack-level audits via single wrapper
~/.claude/scripts/audit-parallel.sh --pack=security --tool=kimi --parallel=6
~/.claude/scripts/audit-parallel.sh --pack=perf     --tool=aider --parallel=4
~/.claude/scripts/audit-parallel.sh --pack=i18n     --tool=opencode --parallel=8
```

Common flags (work on every wrapper): `--tool`, `--parallel`, `--max-tasks`, `--status`, `--ledger`, `--log-dir`, `--dry-run`. Per-worker logs land at `ai/_parallel-runs/<cmd>-<iso>/<row-id>.log`; failed rows surface at end.

**Tradeoffs vs Claude's native parallel**:
- Each worker is a separate tool process (independent context window — no shared scratchpad).
- Token cost ~30–50% higher (each process re-reads project files); offset by using cheaper models (Kimi K2 / DeepSeek).
- 2–3× slower than Claude's native dispatch, but way faster than serial.
- File locking on the ledger handles concurrent row updates cleanly.

### Reading audit failures

Every `ERR` line is anchored to a specific check function in the script. If you grep the script for the failing check name (e.g., `check_audit`, `check_v2_structure`, `check_gap_count_parity`), you'll see the exact regex / condition that triggered.

---

## Guards that refuse — and how to read the refusal

The baseline hooks live in `templates/repo-baseline/.claude/hooks/` and are wired in that folder's
`settings.json`; each header says what it refuses and why. Claude Code runs every hook in the
checkout the session was opened in, while card work edits a git worktree elsewhere — the hooks
below were written for that.

| Refusal | Hook | Why | Way forward |
|---|---|---|---|
| `Blocked by card-record-gate: … its run record or requirement list does not hold:` + `RECORD …` / `OPEN …` lines | `card-record-gate.sh` (PreToolUse `Bash`, `mcp__.*`) | a PR or a move to review for a `/task` card whose record does not hold for this session | build through the routed command here and close each finding; reviewers from another session → act from that session (the message names it). Opt out: `.claude/.no-card-record-gate` |
| `… Name the branch literally — gh pr create --head <branch> …` | `card-record-gate.sh` | `gh pr create` whose branch the gate cannot read while a checked-out card's record does not hold | `gh pr create --head <branch>` |
| the stop blocked, the report naming a worktree | `verify-gate.sh` (Stop) | a block-mode gate failed in the session's checkout or in a worktree this session edited, left uncommitted or committed — only commits this session made after its first edit there count; a branch's earlier commits never hold an ordinary session's stop | fix the cause; the stop that follows a block (`stop_hook_active`) exits 0 and runs nothing |
| `[<worktree>] NOT verified — could not run: <reason>` | `verify-gate.sh` | in a recorded worktree the runner exited 126/127, a test script printed `refract-cannot-run: <reason>`, or a node project declaring dependencies has no `node_modules` (and no Yarn PnP files) | install the dependencies there; nothing is passed in silence and nothing blocks |
| checkouts `stopped at the deadline` | `verify-gate.sh` | all checkouts share one budget, `CLAUDE_VERIFY_GATE_BUDGET` (default 480 s) | run the suite yourself, or raise the budget below Claude Code's 600 s hook timeout |
| `<hook>: .claude/hooks/_edit-root.sh is missing` — a warning, not a block (exit 1; the edit goes through) | `inject-path-rules.sh`, `module-boundaries.sh`, `inject-blast-radius.sh`, `record-edit.sh` | the helper that finds the edited file's worktree is gone, so no rule, boundary or record applied to this edit | re-run `apply-baseline-sync.sh` (or `/setup-project --refresh`) |
| exit 2 from `persist-review.sh` | `persist-review.sh` (SubagentStop) | a reviewer's `refract/findings/v1` object is malformed, breaks the posting bar, or arrived with no `agent_transcript_path` | the reviewer corrects its output; a record is never piped in by hand |
| a review brief refused | `judge-bash-guard.sh` (PreToolUse `Agent\|Task`) | the brief to a review lens names a run and dictates its findings | brief with the run id and paths only |
| reopening a locked acceptance test denied | `test-lock.sh` | a locked test is dropped or loosened only when the requirement it pins changed | to add, tighten or repair one: `lock-acceptance.sh --amend`, which asks nobody; else record which requirement in the run record and report `SPEC_CONFLICT`; `.claude/.test-lock-ask` restores the prompt |

`record-edit.sh` (PostToolUse) never refuses: it lists each file the session edits in a worktree,
which is how `verify-gate.sh` knows which worktrees to gate, and the HEAD each checkout was on at
the session's first edit there, which is how it knows which commits are the session's. An edit made through the Bash tool is
not recorded: no path rule is injected for it, and a worktree changed only through Bash is not
gated.

---

## Common pitfalls

### `--include=<pack>` skips deep extraction

`/setup-project --refresh --include=frontend,migration` only refreshes those packs. It does NOT trigger Phase 4.6/4.7/4.8 DEEP extraction. Result: `<TBD>` markers remain in `_codebase-scan.md` + `_refresh-extract.md`, Phase 5 refuses.

**Fix:** drop `--include`. Use `/setup-project --refresh` for full deep-fill.

### `--minimal` skips deep ceremony

By design. Use only for the lightest existing-project enhancement.

### Mid-run interruption leaves `<TBD>`

If you Ctrl-C or the session ends before Phase 4 completes, `_codebase-scan.md` + `_refresh-extract.md` remain with placeholders. Phase 5 will refuse on next audit. **Fix:** re-run `/setup-project --refresh` to retrigger Phase 4 deep-fill.

### Working tree dirty before `--chain`

Migration `--chain` refuses on dirty working tree (pre-flight check 3). **Fix:** commit or stash before chaining.

### ADR still `Status: proposed`

Migration `--chain` refuses if any phase ADR is `proposed`. **Fix:** review each ADR in `ai/decisions/_phase-N-decisions.md`, edit if needed, change `proposed` → `accepted`.

### `--refine` keeps saying PLATEAU-WEAK even though the score is good

Read the `reason:`. `coverage` means round-one only read part of the source and the score was computed over the part that was read — see [`[SAMPLED]`](#sampled--extraction-read-part-of-your-repo-and-said-so). `score` means the generators failed to anchor a substrate that *was* consumed. Only `signal` means "grow the codebase", and it is the only one the generic WEAK message fits.

### A ported command "loaded the manual and did nothing"

Symptom: you type `/skill:optimize` in Kimi (or run a ported command in Qwen), the tool reads the file, and asks "what now?" — it treated an action command as documentation.

Every generated command carries an **EXECUTE NOW preamble** for exactly this reason (`scripts/_adapter-emit.sh`, invariant 1 — PREAMBLE); a ported command without it loads as inert reference. The global lane once regenerated commands for `kimi` and `qwen` with no preamble while `claude` / `gemini` / `opencode` / `codex` had one. Both emitters now share `scripts/_adapter-emit.sh`, sourced by `sync-to-global.sh`, `apply-adapter-sync.sh` and `audit-adapter-coverage.sh`, so the two lanes cannot drift apart that way again.

**Fix:** re-run `./scripts/sync-to-global.sh --apply` from the clone — the copy-based tools (Gemini, OpenCode, Kimi, Qwen, Codex) need a re-apply after any upstream change, unlike Claude Code, which is symlinked and takes effect immediately. If a ported file still opens without the `<!-- EXECUTE NOW preamble … -->` block at the top, that file is pre-repair; delete it and re-apply.

### Adapter sync stale

After editing this repo's pack files, `<frontend-v2>/.claude/` doesn't auto-sync (unlike `~/.claude/` which is symlinked). **Fix:** re-run `/setup-project-adapters` from inside the target project, OR manually `cp` the pack files (the migration-pack pattern we did this session).

### Phase 5 demands ≥3 structural recommendations

On any codebase ≥1000 LOC. Section 15 of `_codebase-scan.md` must list ≥3 concrete proposals (not minor isolated changes). The audit refuses on fewer.

---

## New device setup

Full restoration after `git clone` on a new machine:

```bash
# 1. Clone the repo to a stable location (NOT at ~/.claude/)
git clone <remote> ~/Workspace/Projects/refract

# 2. Create the global symlinks
cd ~/Workspace/Projects/refract
./scripts/sync-to-global.sh            # dry-run first
./scripts/sync-to-global.sh --apply

# 3. Restore ~/.claude/settings.json from backup
#    (NOT auto-synced — user-managed)

# 4. Verify the symlink farm
./scripts/verify-sync.sh
```

Per-target-project setup:
```bash
cd /path/to/some/project
/setup-project --refresh    # brings <project>/.claude/ to the current Refract; project lines kept
```

Target-project `.claude/` files are **copies, not symlinks** — they need re-sync after pack edits via `/setup-project --refresh`, which three-way merges each file against the version it was installed from (see [`/setup-project --refresh`](#setup-project---refresh--what-it-merges-and-what-it-leaves-for-you)).

---

## See also

- `README.md` — install + commands index + workflow examples
- `docs/INSTALL.md` — the three install routes and what each one does *not* give you
- `docs/COMMANDS.md` — prose reference for the top-level commands: modes, flag semantics, routing boundaries, workflows
- `docs/CHEATSHEET.md` — the **generated** one-row-per-command index of *every* command and flag (core + packs + domains + baseline). This is the exhaustive flag surface; `COMMANDS.md` is the explained one
- `docs/RETRIEVAL.md` — `pack-search.py` / `/recall`: what is indexed, what is deliberately not, and the honest limits
- `docs/setup-project-cheatsheet.md` — quick flag lookup
- `templates/critical-execution-rules.md` — the rules every `/setup-project` run obeys
- `templates/decision-engine.md` — how the orchestrator decides what to do per-mode
- `templates/phases/` — every phase's responsibilities and contracts
