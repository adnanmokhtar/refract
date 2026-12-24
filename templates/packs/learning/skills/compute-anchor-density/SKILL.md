---
name: compute-anchor-density
description: Use in /setup-project --refine Phase 5.5 or /health to score how well a generated file is tied to this project (names, paths, signals, specificity; 0 to 100), pick the ones under 70 for rewriting, and say when another round adds nothing (PLATEAU-DEEP, PLATEAU-WEAK with its reason, NOT-PLATEAU).
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: compute-anchor-density

There is no scorer script: you score by the tables below. Label every score `model-scored` and print the counted names, paths and signals beside it. A small change between two runs on an unchanged tree is noise.

## Mechanical halt

- Count only what resolves: a name found in the extraction, a file that is on disk. Never count one to lift a score.
- A verdict is `PLATEAU-DEEP`, `PLATEAU-WEAK` or `NOT-PLATEAU`. Never a bare "plateau reached".
- `PLATEAU-WEAK` always has a `reason`. Without one, do not print the verdict.
- A signal the extraction does not have scores 0, noted `<NOT-DETECTED: <category>>`.

## Inputs

- `artifact_path`: a file in `.claude/{agents,rules,commands}/`, `.claude/skills/*/SKILL.md`, or `ai/*.md`.
- `extracted_codebase_path` (`.claude/_extracted-codebase.md`); `refine_extract_path` (`.claude/_refine-extract.md`, optional, needed for a high signal score).
- `sampled_sections`: headings in `_extracted-codebase.md` marked `[SAMPLED: <seen>/<present> <unit>]`. Not passed in: grep for them. They affect the verdict only, never an axis.
- The last `.claude/_setup-quality.md`: earlier scores, and any `coverage-accepted:` line a person wrote.

## Procedure

### Step 1: Find the project block

```
<!-- project-specific:start -->
## Project-specific (…)
<!-- project-specific:end -->
```

Leave that example fenced: markers count only at column 0 outside a fence (`scripts/apply-anchors.sh`, `scripts/audit-anchoring.sh`).

- No markers: score 0, reason `markers-missing`. Round one failed there; run Phase 4.6 again, not REFINE.
- `ai/*.md` uses `<!-- refine-enriched:start -->` / `<!-- refine-enriched:end -->`. None there: score the whole body, name density at most 12.
- Score the text between the markers only. Length earns nothing.
- The generated block is two lines on purpose: where the artifact applies, and which section of `codebase-profile.md` to read (`**Project facts**`). The pointer scores nothing on any axis. Never copy the profile's facts into a block to raise its score; add what only this artifact needs.

### Step 2: Name density (0 to 25)

Different names of this project: class, function, module, table, column, migration, endpoint. Each counts once. Outside libraries do not count. Each must appear word for word in some section of the extraction; one that does not is a miscitation: minus 5.

| Names | 0 | 1-2 | 3 | 4 | 5 | 6+ |
|---|---|---|---|---|---|---|
| Score | 0 | 8 | 13 | 18 | 22 | 25 |

### Step 3: Path density (0 to 25)

File paths or `file:line`. The file must exist and have that many lines; if not, minus 5 each.

| Paths | 0 | 1 | 2 | 3 | 4 | 5+ |
|---|---|---|---|---|---|---|
| Score | 0 | 8 | 13 | 18 | 22 | 25 |

### Step 4: Signal density (0 to 25)

Different kinds of deep signal the block uses, by name and with at least one of its fields (citation, count).

| Signal | Where in `_refine-extract.md` |
|---|---|
| domain-entity | Domain entities |
| invariant | Domain entities, `invariants:` or `cross_entity_invariants` |
| lifecycle-event | Domain entities, `lifecycle_events:` |
| flow | Flows |
| hot-path | Hot paths |
| n+1-citation | Hot paths, `n_plus_1_sites:` |
| missing-index | Hot paths, `missing_indexes:` |
| layer-or-boundary | Architecture |
| emergent-convention | Conventions (emergent) |
| contested-convention | Conventions (emergent), `contested_conventions:`; or a `[CONTESTED: …]` row in `_extracted-codebase.md` § Conventions |
| failure-theme | Failure history, `recurring_themes:` |

Count it when that phase's gate was STRONG or MEDIUM, never WEAK. A convention the code is split on counts as much as a settled one: it stops an agent from "fixing" the other half.

Score: 0, 1, 2, 3, 4, 5+ signals give 0, 8, 13, 18, 22, 25.

### Step 5: Specificity (0 to 25)

Take every line that tells the reader to do, prefer, avoid or check something (must, never, use, call, extend, validate, …). It is **grounded** when that same line holds a name from Step 2, a path from Step 3, or a number from the extraction. "Follow the team's established patterns" is not.

| Grounded ÷ all | 0.80 or more | 0.60 | 0.40 | 0.20 | less, or no such lines |
|---|---|---|---|---|---|
| Score | 25 | 18 | 13 | 8 | 0 |

Then minus 5 for each unfilled placeholder (`<TODO>`, `<entity>`, `the project's <X>`), never below 0.

### Step 6: Total and class

| Class | Total | What REFINE does |
|---|---|---|
| DEEP | 85 or more | skips it |
| ANCHORED | 70 to 84 | skips it, unless `--aggressive` |
| SHALLOW | under 70 | rewrites the block |
| MISSING | 0: no markers or an empty block | round-one fault, listed apart |

### Step 7: Plateau verdict for the run

```
plateau_delta    = average now - average last run
plateau_consumed = signals used by the files ÷ signals in _refine-extract.md
coverage_blocked = there are sampled_sections AND no coverage-accepted: line names their present figures
```

| Verdict | When |
|---|---|
| `NOT-PLATEAU` | `plateau_delta` over 2, or no earlier run |
| `PLATEAU-DEEP` | `plateau_delta` 2 or less, and `plateau_consumed` 0.85 or more, and average 80 or more, and not `coverage_blocked` |
| `PLATEAU-WEAK` | `plateau_delta` 2 or less, and any of the other three fails |

Both plateaus tag each file `LEAVE-DEEP-IDEMPOTENT`; WEAK adds `weak_phases:<list>`.

**The reason for WEAK, first match wins. Each asks for a different action:**

| `reason` | When | Tell the user |
|---|---|---|
| `coverage` | `coverage_blocked` | read more of the code you have: extract again without `--lightweight`, or raise the sample in `extract-codebase-overview` § Step 8. Not "write more code" |
| `signal` | `plateau_consumed` under 0.85 | the extraction was thin: list every weak phase and its action below, then run again |
| `score` | average under 80 with enough signal used | the writing step is at fault, not the code: look at Phases 4.6 and 4.7 |

Coverage can only lower a verdict. It never raises a score.

**`coverage-accepted: <name>@<iso> — <seen>/<present> <unit> reviewed`** in `.claude/_setup-quality.md` lifts the block for those figures only. A person writes it after reading `## Coverage`. This skill never does.

**Weak phases, all of them listed:**

| Phase | Action |
|---|---|
| 2.7 entities | more domain models, migrations, schemas |
| 2.8 architecture | clearer module boundaries, shared middleware |
| 2.9 flows | trace more endpoints (5 or more) |
| 2.10 conventions | patterns must repeat 5 times or more |
| 2.11 hot paths | monitoring config, more git history |
| 2.12 failures | 30 commits or more, or `--include-incidents=<path>` |

## Output

Phase 5.5 collects these into `.claude/_setup-quality.md`. Per file:

```json
{ "artifact": ".claude/rules/<name>.md", "name_density": 22, "path_density": 18, "signal_density": 22, "specificity": 25,
  "total": 87, "classification": "DEEP", "signals_consumed": ["domain-entity", "hot-path", "n+1-citation", "missing-index"],
  "deductions": [], "miscitations": [], "delta_from_prior": 45, "plateau_idempotent": false }
```

Per run (`reason` is `"signal"`, `"score"` or `"coverage"` when WEAK, else `null`; it cannot be worked out from `weak_phases`):

```json
{ "run_timestamp": "<iso>", "artifact_count": 18, "avg_score": 81, "avg_score_prior": 80, "plateau_delta": 1,
  "plateau_consumed": 0.92, "sampled_sections": ["## Conventions [SAMPLED: 10/412 files]"], "coverage_accepted": null,
  "weak_phases": [], "weak_phase_actions": {}, "verdict": "PLATEAU-WEAK", "reason": "coverage",
  "verdict_message": "Plateau reached (WEAK, reason: coverage): average 81, 92% of signals used, but 1 section was read in part. Read more of the code first." }
```

`verdict_message` names the class, the reason and, for `signal`, every weak phase with its action.
