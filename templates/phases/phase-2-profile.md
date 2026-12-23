---
phase: 2
name: profile
applies-to-modes: [ENHANCE, REFRESH, REFINE]   # UPGRADE runs as REFRESH; CREATE runs only the short form in section 2.0
inputs: [target-repo, mode]
outputs: [codebase-profile.md, .claude/_extracted-codebase.md, .claude/_extracted-business.md, .claude/_extracted-idioms.md, detected-tracks, technical-signals, business-domain, .claude/_refine-extract.md (REFINE only)]
exit-criteria: profile and extraction files written; tracks scored; open points marked
---

# Phase 2: profile the code

Order: 2.0, profile, 2.x, 2.y, 2.5, 2.6, then 2.7 to 2.12 (REFINE).

Phase 4 writes only what these files say. A shallow extraction gives a generic setup.

`--lightweight`: `codebase-profile.md` only, at most 3 base classes, recorded as `[SAMPLED: 3/<all> bases]`. `_extracted-idioms.md` is still written when `ai/declared-idioms.md` has rows, with § Foundations.

## Provenance discipline

Every fact in an extraction file carries one of three marks. There is no fourth.

| Mark | Means |
|---|---|
| `[found: <path:line>]` | Read in the source. A `<path:line>` on the row counts |
| `[inferred: <basis>]` | Worked out from structure or names. The basis is required |
| `[unconfirmed]` | It matters and the repo cannot show it: a question for the team, in the plan |

- No mark and no citation: invalid. Cite it, or downgrade it.
- **A citation proves a file, not all files.** A claim about many files from a sampled section is `[inferred: <basis>; sampled <seen>/<present> <unit>]`, even when its citation is right.
- Phase 4 builds rules on `[found:]` only. An `[inferred:]` claim is checked in the source first, or keeps its mark. Never close an audit finding on an `[unconfirmed]` claim.
- `[SAMPLED: <seen>/<present> <unit>]`: part was read, less certain. `[EXTRACTION-WEAK: …]`: nothing found, the track is copied (`phase-4.0-preflight.md` § 4.2). Do not mix them.
- `_extracted-business.md` spells the three `[CONFIDENT]`, `[INFERRED]`, `[UNKNOWN]`.

## 2.0 Run the extraction

Run the skill `extract-codebase-overview` (`~/.claude/templates/packs/learning/skills/extract-codebase-overview/SKILL.md`). It writes `.claude/_extracted-codebase.md`, runs 2.5, and runs `extract-business-context` for `.claude/_extracted-business.md`.

- **CREATE**: its steps 1 and 2, and the one business question. The rest is `_TBD: populate as code is written_`.
- **ENHANCE, REFRESH, REFINE**: all steps. The heavy walks go to parallel readers.
- **REFRESH** also merges `.claude/_refresh-extract.md`. The code wins on what code shows: stack, paths, names, tests, data access, errors. The extract wins on what a person decided: domain, intent, terms, corrections, ADRs, custom rules. Signals and conventions take both. Write each contradiction under `## Stale extract items` in the profile, one line each.

### 2.0.a Shape and members

Give the skill Phase 1's `repo_shape`, `shape_signal` and `members` (`name`, `root`, `manifest`), word for word, next to `project_root`. It never detects them again: a manifest scan answers `single` for the shapes that have no manifest.

**HALT** when `members` has 2 or more entries and `_extracted-codebase.md` shows one `## Repository shape` entry or one census bucket. Run its steps 2 and 2.5 again with the list.

## Profile content

Write `.claude/codebase-profile.md`. Each field names its section in `_extracted-codebase.md`.

**`apply-anchors.sh` looks for five H2 headings, spelled exactly: `Architecture`, `Naming`, `Testing`, `Data access`, `Error handling`.** A number before them is fine. None found: it exits 3.

Fields 1 to 10 and 15 are answered once per member, tagged `<value> [member: <name>; <files_cited>/<present> files]`.

- **Never average two members into one value.** It is wrong for both, and every agent will "fix" correct code to match it. Two answers are the finding: write both.
- Files present and 0 cited: `<TBD: unwalked, <present> source files, 0 cited>`. It never takes its neighbour's answer.
- "All members agree" needs `files_cited > 0` for every member.

1. **Architecture**: layers and dependency direction, from imports.
2. **Base classes**: with 3 or more extenders. Empty is a valid answer.
3. **Naming**: files, symbols, suffixes.
4. **Aliases**.
5. **Testing**: framework, names, folders, mock style.
6. **Data access**: base repository, tenant and soft-delete filters.
7. **Error handling**: root error class, where it becomes HTTP.
8. **Observability**: logger, metrics, traces, correlation id.
9. **Auth**: method, guards.
10. **i18n**: library, locales, key style.
11. **Technical signals**. Phase 4.4 reads these two keys; the names are exact keys of `~/.claude/templates/domains/_registry.md`:

    ```
    technical_signals: [multi-tenant, background-jobs]
    technical_signal_confidence:
      multi-tenant: partial 117/242
      background-jobs: confirmed 40/40
    ```

    - One confidence row per key: `<key>: <confirmed|partial|absent> <seen>/<population>`, the same as in the extraction. An `absent` key is not in the array.
    - Easy to miss: thumbnails, ffmpeg, image resize = `media-processing`; HLS, DASH, byte ranges, DRM, playback = `streaming-delivery`; queues, workers, cron = `background-jobs`; websocket, SSE, presence = `real-time`; row-level security = `multi-tenant`; CDN or `Cache-Control` = `caching`; presigned or multipart = `file-upload`; a callback URL = `webhook`.
    - No key fits: `[SIGNAL-UNMAPPED: <what>]`.
12. **Business domain**: § 2.x.
13. **Anti-patterns**: counts of debug prints, `any`, swallowed errors. Do not fix them.
14. **Phase and status**: what the docs say against the code.
15. **Concurrency**: the parallel primitive in use, with citations; the shared bounded helper, if any; the limits seen; the database pool size; the cancellation primitive; count of `await` inside loops on hot paths. Two primitives in use: `[CONCURRENCY-DRIFT: <a> at <n> sites, <b> at <m> sites]`, for the person to choose. Skip it in a stack without concurrency.
16. **Migration layout**: two versions side by side (`v1/` and `v2/`, `legacy/` and `new/`, `_v2` or `-next` twins, two route trees), a README that says so, or `ai/migration/`. Record `migration_layout_detected: true|false`, `migration_ledger_present`, both roots, the naming, the ledger, the list of V1 features, the switch. `true` selects the `migration` pack. A hint and no proof: `[MIGRATION-WEAK]`, and ask once.
    - In ENHANCE, `true` means you also fill `_refresh-extract.md` § 9 now: the audit wants it and Phase 0.2 does not run. Nothing to map: `no mappable V1→V2 pairs yet — <reason>`.
17. **Repo shape**. Phases 3, 4.0 and 4.2 read this by key:

    ```
    repo_shape: monorepo
    shape_signal: "<the Phase 1 row>"
    members:
      - name: <member-a>
        root: <path/to/member-a>      # `.` for single
        manifest: <path, or (none)>
        stack: <language + framework found here>
        tracks: [<stack tracks this member needs>]
        src_glob: <path/to/member-a>/**
    is_multi_track: true
    track_roots:
      <track>: "<glob>[,<glob>]"
    ```

    - `is_multi_track` is `true` for 2 or more different stack tracks over all members, in any shape. The five always-on tracks do not count.
    - `track_roots`: the `src_glob` of each member that has the track. In `single`, the folder that holds that track's code. Never `**`: that scopes nothing.
    - Stack unknown: keep the member, `stack: <TBD: undetermined>`, `tracks: []`. No member known: `[SHAPE-UNRESOLVED]`, and never fall back to `single`.

### 2.x Business domain

Match entity names, routes, folders and packages with each domain's words in `~/.claude/templates/business-domains/_registry.md`. The README is only a hint.

- 3 or more signals for a domain: it applies. Several can apply together.
- Two that clash, or none: ask once, naming what you saw. CREATE takes it from the prompt.
- Write `business_domain:` or `business_domains: [...]`. Phase 4.4b reads it.

### 2.y Project intent

From the prompt, the README, the manifest description and `ai/status.md`, in that order. Write `## Project intent` with eight facets: mission in one line, users, business model, maturity, success measures, constraints, anti-goals, alternatives.

- Constraints name **every** regulatory regime that applies (GDPR, PCI-DSS, HIPAA, SOC2, a national one). Phase 4.4b.1 reads them.
- Already in `ai/`: confirm, do not ask. Missing: ONE message with your guesses as defaults.

## 2.5 Idioms

Always write `.claude/_extracted-idioms.md`, except in CREATE. Run `extract-base-class-idiom` once per unit, at most 6 at a time, with `unit_path`, `unit_kind` and that file as `output_path`. A project can match several rows.

| 3 or more | `unit_kind` | Section |
|---|---|---|
| classes extend it | `base-class` | `## Base classes` |
| callers of a `use<X>` function | `composable` | `## Composables / Hooks` |
| uses of a shared component | `wrapper` (name the raw element it wraps) | `## Wrappers` |
| imports of a service or utility | `service` | `## Shared services` |
| uses of a generic type | `type-primitive` | `## Type primitives` |

Skip a unit with fewer than 3 dependents, or a wrapper under 50 lines with no behaviour of its own.

```markdown
---
project_kind: <kind>
extraction_strategy: class-inheritance | composables | shared-wrappers | shared-services | type-system | minimal | mixed
patterns_matched: [<list>]
extracted_at: <iso>
approved_by:
approved_hash:
---
# Project idioms: <project>
## Strategy
## <the sections above that apply>
- <Name> (<path>) — <role> — <count> <extenders | callers | usage sites | importers>
## Tokens, ## API conventions, ## Schema conventions   (Foundations)
## Conventions
- <Naming | Layering | Error handling>: <value> [found: … | inferred: …]
```

Nothing matched: `extraction_strategy: minimal`, `idioms: []`, a note why, and still the declared units and foundations. Nothing found in more than 1000 lines of code: `[EXTRACTION-WEAK]` in the plan.

### Declared units

`ai/declared-idioms.md` lists units people made on purpose.

- Extract every row with its `kind`, whatever its count. The row carries the real count and ends `[declared: ai/declared-idioms.md]`. The audit reads that mark.
- Its path is gone: one line in `## Strategy`, exactly `- declared but missing: <path>`.
- Never write `ai/declared-idioms.md`.

### Foundations

Written whenever the project has them; the UI commands and `/polish` stop without them.

- `## Tokens`: run grep 0 of `templates/packs/ui-ux/skills/design-token-audit/SKILL.md`; in native apps read the theme files. One `### <category>` each (Color, Spacing, Type, Radius, Shadow, Motion, Z-index), rows `- <name> = <value> [found: <path:line>]`. None: `## Strategy` says `no token source found`.
- `## API conventions` when it serves HTTP: casing, envelope, error shape, paging, paths, versions, ids.
- `## Schema conventions` when it has a schema: table and column case, plural, key names, timestamps, soft delete.

A convention is `- <axis>: <shape> [found: <path:line>] (<n>/<total>)` when it holds in at least 80 % of the sites **and** 90 % of the files added in 6 months (`git log --diff-filter=A --since=6.months`). No history: the first test alone, marked `(history-blind)`. Else `- <axis>: split — <shape> <n>, <shape> <m>`: undecided, and the person chooses later. Never write `ai/conventions.md`, `ai/api-conventions.md` or `ai/schema-conventions.md` here.

### Oracle approval

Leave `approved_by` and `approved_hash` empty, and never stamp them yourself. A later run keeps both lines as they are: a hash that no longer matches tells the person to read again. They stamp it with the output of `grep -v '^approved_' .claude/_extracted-idioms.md | shasum -a 256 | cut -c1-12`. A warning, never a stop.

## 2.6 Coverage

### 2.6.a Tracks

- **Load-bearing**: its signal is in the profile (`templates/packs/_registry.md`).
- **Always-on**: `delivery` (first), `security`, `code-quality`, `documentation`, `learning`.
- **Not applicable**: no signal. Never a gap; list it, so the person can check the filter.

### 2.6.b Gaps

Read `_pack-coverage-report.md` per track, never a total for the repo: 25 agents can hide a security track with none. `--minimal` counts only the track's `_essentials.md`. Add missing baseline files (`phase-4.0-preflight.md` § Required baseline files).

### 2.6.c Report

Before the delta in the plan: per load-bearing and always-on track, installed/shipped for each kind; then not applicable, with the reason; then baseline gaps; then the total to add.

In REFRESH, compare with the backup. **Something that was there and will be gone: HALT.** Add it again, or get the person's yes.

### 2.6.d Decide

"No work" needs all of Rule 1 (`templates/critical-execution-rules.md`). Any gap in a needed track is work, even with no prompt.

## 2.7 to 2.12 Deep extraction (REFINE, not `--lightweight`)

Run each skill; its page has the procedure, the quality gate and the output shape. All write into one `.claude/_refine-extract.md`.

| Phase | Skill | Run | Skip when |
|---|---|---|---|
| 2.7 | `extract-domain-entities-deeply` | once per business domain | no schema or ORM |
| 2.8 | `extract-architecture-deeply` | once | |
| 2.9 | `extract-flows-deeply` | after 2.7 | |
| 2.10 | `extract-conventions-emerging` | once | |
| 2.11 | `extract-hotpaths` | once | |
| 2.12 | `extract-failures-from-history` | once | fewer than 30 commits and no incident docs |

- `--max-subagents=<N>`, 8 by default, is the limit at one time for all of REFINE. The rest waits its turn.
- 2.12 reads the repo and its git log. Incident documents only with `--include-incidents=<path>`. Never an outside tracker.
- A weak result is `[REFINE-WEAK: …]`: that topic keeps its first-round text.

Begin the file with the date, the last commit, `## Extraction quality summary` (STRONG or WEAK and the counts, per section) and `## Round-two strategy` (which artifacts are rewritten, which stay, which files are new).
