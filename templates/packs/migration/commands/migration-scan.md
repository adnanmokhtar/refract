---
description: "List every V1 feature at a pinned commit and map it to V2 or <unmapped>: routes, screens down to tabs and menus, jobs, tables, with a six-axis dead-code check. Writes the ledger. First step of a phased migration; --record-v1-inventory keeps V1 for later audits without it."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /migration-scan

Lists and maps; writes no product code. Run it first, after an abandoned migration, or after a big V1 or V2 change. A finished migration uses `/migration-final`.

**Trust nothing:** every row it writes is `status: unverified`, even one that said `done`. **Every V1 feature gets a row.** A `v1_path` is a real file at the pin; a `v2_path` is a real V2 file or `<unmapped>`, never a planned one (a planned home goes in `notes:`). No `etc.` or `...` in a row. A V1 module that cannot be read halts the scan.

Roots, stack and cutover mechanism: `_v2-anchors.md`. Row shape and statuses: `ai/patterns/migration-ledger.md`.

## Flags

| Flag | Effect |
|---|---|
| `--scope=frontend\|api\|all` | default `all` |
| `--pin=<sha>` | V1 commit to read; default the ledger's `v1_commit_pinned`, else V1's HEAD |
| `--since=<commit>` | only features whose V1 files changed since; other rows keep their status |
| `--include-deferred` · `--include-deprecated=<re-scan\|skip>` | look again at deferred rows · at deprecated ones (default `skip`) |
| `--include-dead` | keep features the dead-code check refused; each needs `--caller-evidence=<path:line>` or a `caller_evidence:` in its row; logged in `_history.md` |
| `--external-consumer=<ids>` · `--in-development=<ids>` | called from outside the repo (still needs one live axis) · not wired yet; neither is dead |
| `--record-v1-inventory` | keep V1's lanes for audits with no V1 (last section) |
| `--workspace` | one ledger over sibling repos, found through `PROJECTS.md` or `SIBLINGS.md` |
| `--max-subagents=<N>` | cap on parallel readers |

## 1. Read V1 at the pin, from a copy

The live V1 folder is never opened: a moving branch would make the ledger describe a V1 that never existed.

```bash
export GIT_OPTIONAL_LOCKS=0; RUN="$(mktemp -d "${TMPDIR:-/tmp}/migration-scan.XXXXXX")"; : > "$RUN/stamp"; mkdir "$RUN/v1"
PIN="${PIN:-$(awk '/v1_commit_pinned:/{print $2; exit}' ai/migration/ledger.md 2>/dev/null)}"; PIN="${PIN:-$(git -C "<v1-root>" rev-parse HEAD)}"
git -C "<v1-root>" archive "$PIN" | tar -x -C "$RUN/v1"; echo "V1 snapshot: $PIN → $RUN/v1 ($(find "$RUN/v1" -type f | wc -l | tr -d ' ') files)"
# V1 inside a subfolder of its repo: archive "$PIN:<subdir>" from the repo top
PI=.claude/skills/paired-inventory/scripts/pair-inventory.py
python3 -I "$PI" --v1="<v1-root>" --pin="$PIN" --v2="<v2-root>" --pair-map=ai/migration/pair-map.tsv --out="$RUN/pi" > "$RUN/candidates.tsv" 2> "$RUN/pi-ledger.txt"; echo "pair-inventory exit $?"
```

Exit 4 is a blocked lane or a write: read `pi-ledger.txt` before using a count. Before step 5 writes, `find "<v1-root>" "<v2-root>" -newer "$RUN/stamp" -type f -not -path '*/.git/*' -not -path '*/node_modules/*'` prints nothing.

## 2. List

**Server.** Rows come from the lanes in `$RUN/pi/v1/`: `I-ROUTES` (method, path, handler), `I-SCHED`, `I-SIDE` (observers, listeners, jobs), `I-SCHEMA`. Group by handler class or route prefix; each group is a row. A blocked lane is read by hand, and the report says which.
Then prove nothing was dropped: list every V1 folder that holds source files (not only those with a module file: listener folders, helper services and static policies have none). Each maps to a row, an umbrella exclusion with a reason (`structural-only`, `shared-library-no-features`, `build-tooling-only`), or a dead row. Print `dir_walk_total: N; mapped_to_rows: M; umbrella_excluded: K; dead_excluded: L`. `N ≠ M + K + L` halts with the unmapped paths.

**Screens.** Walk every place a user can click, not only routes: tabs, tabs inside tabs, sidebar items and groups, dialogs with tabs, accordions, child and dynamic routes, bulk and row menus, view files with their own actions. Each is an entry with its full click path ("Settings > Appearance > Colours > Primary") and its leaf component. A component file no route, tab list or reachable state renders is a dead-code candidate, not a feature.

**V2** the same way. Then map each V1 leaf to its V2 leaf; no counterpart is a `nav-drift` gap.

**Dead code.** Axes 1 to 5 (app callers, tests other than its own, cron, route or event registration, deploy config) with `~/.claude/scripts/migration-reachability.sh --compute <feature> --symbol=<name>… --v1-root="$RUN/v1"`; axis 6 is 90 days of production traffic, `n/a (unwired)` with no telemetry. A search error is BLOCKED, never zero. Dead means zero on all six and, for a screen component, no reachable tab, route or state renders it.

Above about 60 files split the reading by module; each reader returns rows, not summaries.

## 3. Read how V2 is built

`ai/architecture.md`, `ai/conventions.md`, `ai/patterns/v1-patterns-crossref.md` when present, two or three files per module.

## 4. Compare the oracles

Hash `_extracted-idioms.md`, `ai/conventions.md`, `ai/architecture.md` and the crossref against the hashes in `ai/migration/_session-digest.md`. A change is reported as "Oracle drift detected": which file, what moved, which rows cite it, and `/migration-recheck <area>` or `/migration-replan --include-drifted`. No status changes by itself. Save the new hashes.

## 5. Write

- **`ai/migration/ledger.md`**: one row per feature, notes kept by id, with `v1_commit_pinned: <PIN>`, `parity_test: missing` and `reachability:` (`app_source_callers`, `test_references`, `cron_scheduler`, `route_registration`, `infra_deploy`, `production_telemetry`). A dead one: `status: deprecated`, `deprecation_reason: dead-v1-no-callers`, `dead_evidence:`, `parity_test: skip`.
- **`ai/migration/scan-report.md`**: pin; V1 structure and V2 structure (framework, layout, routes, data, conventions), the first ending with the folder count above; structural deltas `| Concern | V1 | V2 | Migration impact |`; feature inventory `| ID | Feature | V1 path | V2 path | V2 status | Parity test | Notes |` with totals by domain; dead features with their axes; umbrella exclusions; gaps (`missing-in-v2`, `divergence`, `shape-only`); recommended phases.
- One line in `ai/migration/_session-digest.md` and in `ai/index.md`.

Check: every V1 entry has a row, ids unique, every `v2_path` exists or is `<unmapped>`, every pin equal. A V1 module with no V2 home is an architecture decision for the user.

## Output

Features, mapped, gaps, dead, recommended phases, the two paths. Next: `/migration-plan`.

## `--record-v1-inventory`

The only write into `ai/migration/v1-inventory/`; nothing is written into V1.

```bash
python3 -I "$PI" --record-v1 --v1="<v1-root>" --pin="$PIN" --out=ai/migration/v1-inventory 2> "$RUN/record.txt"; echo "record exit $?"
# round trip: an audit without V1 must read every lane
python3 -I "$PI" --v2="<v2-root>" --v1-inventory=ai/migration/v1-inventory --ledger=ai/migration/ledger.md --pair-map=ai/migration/pair-map.tsv --out="$RUN/solo" > /dev/null 2> "$RUN/solo-ledger.txt"; echo "solo exit $?"
grep -E 'blocked|stale-v1-inventory' "$RUN/solo-ledger.txt" || echo "record → solo round trip: every lane fresh at $PIN"
```

Record again when the pin moves (`stale-v1-inventory`) or a lane module changes (`blocked (extractor changed since record; re-record)`). A blocked lane is reported, never recorded as empty. Spell the V1 root as the anchors do.
