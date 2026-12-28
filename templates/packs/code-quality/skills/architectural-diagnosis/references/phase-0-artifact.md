# The Phase 0 artifact `/optimize` reads

Written to `ai/optimize/_architecture-decisions.md` and checked by `~/.claude/scripts/validate-optimize-artifacts.sh`, so headings and field names stay exactly as below. It also refuses a `### F-A-` section with no `path:line` in backticks, and, outside code, a line ending in `...`, `etc.`, `and so on`, `by inspection` or a count like `20+ modules`.

1. Pin `git rev-parse HEAD` in the header.
2. Run `scripts/architectural-diagnosis.sh`; copy `$TMPDIR/arch-diag/_dep-graph.json` (rows `{from, to, layer_from, layer_to}`) to `ai/optimize/_dep-graph.json`.
3. Write `ai/optimize/_responsibility-map.md`: per module, its exports and one line saying what it owns.
4. Put every candidate through the page's four conditions and a second reader.
5. Per finding: `<path:line>`, closure verb, cascade (the smaller findings it dissolves), net lines, risk.
6. Order: largest cascade first, and an abstraction before the split that uses it.
7. Run the validator; the graph must hold the pinned commit's rows. A check with no signal is `NOT RUN` with the reason.

```markdown
# Architecture decisions — generated <iso>
> Commit <sha> · PROJECT_KIND <kind> · lanes: dependency-cruiser 18.5.0 (apps/api, apps/web), lizard 1.24.0
> Layer rules: eslint.config.mjs:393-480 (declared) · ai/modules.md: 0 boundary lines · BASE: none (whole repo)

### F-A-001 — cyclic-dependency [P1]   [report-flagged]
- **Class**: §2 · ISO/IEC 5055 maintainability (circular dependency) · runtime, through barrels
- **Evidence**: `src/features/orders/scanner/lib/export.ts:1` imports the delivery/review barrel; closes at `src/features/delivery/review/components/ReviewPanel.tsx:24` (12 files, 3 slices)
- **Measured**: dependency-cruiser no-circular, value edges only; the project's gate reports 0 (trap 4)
- **Impact**: crosses declared slice boundaries · unproven link: boot order: settling step `smoke-verify` with that route first
- **Closure verb**: decouple-cycle (the summary helper moves to the delivery core) · **Cascade**: 0 · **Net lines**: ±0 · **Risk**: low

## Class coverage
  §1 layer-violation      checked (declared: ESLint at error → tool-owned; 108 default hits, all exempted)
  §2 cyclic-dependency    checked (1 runtime cycle → 1 flagged)
  §3 bottleneck-module    checked (6 above p99, all shared kernel → Hardening) · Live, unreviewed (21 SDP edges)
  §4 god-module           checked (8 above p99, all composition roots, § 57)
  §5 anemic-module        checked (no rich-domain ADR → 0)
  §6 wrong-level          checked (0 hits)
  §7 cross-cutting dup    checked (20 directories, ≤ 2 files each)
  §8 missing-abstraction  checked (6 retry loops / 4 modules → 1 Advisory)
  §9 hotspot              checked (82 → 46 at fix share ≥ repo → 1 finding) · Live, unreviewed (45 rows)
```

Then `## Decision summary` and `## Application order (foundation phase)`. `[report-with-fix]` rows carry their proof; `[report-flagged]` rows name the open link and the step that settles it. No finding at all: write "Codebase already architecturally clean; tactical sweep proceeds directly" with the class coverage. Every finding high-risk: stop, list each with its risk in one line, and let the user pick. Declared rules that contradict the folders: say so, follow the declared rules, and report the drift as its own row.

## The four evidence blocks (all required)

```
## Phase 0 — Dependency map evidence
Source files walked: <count>   (the pre-flight's "files" line)
Import statements parsed: <count>   (its "edges" line; type-only counted separately)
Sample (first 20 rows; full graph at ai/optimize/_dep-graph.json):
  <module-A> → <module-B>  (via <import-statement-path:line>)

## Phase 0 — Responsibility map evidence
Source: ai/optimize/_responsibility-map.md
Sample (first 20 modules):
  <module-path>: owns <responsibility>; exports <symbol-count> symbols at <path:lines>

## Phase 0 — Layer attribution evidence
Layer rules read from: <the declared rule file:line, ai/architecture.md, or "default: candidates only">
Modules attributed (per layer):
  <layer>: [<module-paths>]

## Phase 0 — Detector run evidence
For EACH of the 9 detectors, paste:
  Detector: <detector-name>
  Modules scanned: <count>
  Fingerprint matches: <count>   (and the repo cut-off it was measured against)
  Sample matches (first 10):
    - <path:line>: <fingerprint-excerpt>
  No-match modules: <count>
```

An empty block fails like a missing one, and at least one `Modules scanned:` is above zero.
