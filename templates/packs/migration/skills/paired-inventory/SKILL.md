---
name: paired-inventory
description: "Use to list V1 and V2 side by side before judging a port: routes, guards, rules, enums, errors, effects, jobs, scopes, tables, money and settings, as keyed rows and their differences. The engine under every migration detector; prints candidates, never findings."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: paired-inventory

`scripts/pair-inventory.py` reads both trees with a reader per stack, gives every route, guard, rule, table and job one key, and prints what differs. `surface-parity-scan`, `semantics-parity-scan`, `side-effect-parity-scan`, `cutover-routing-scan` and `data-cutover-orchestrate` call it. Run it yourself only for the raw lists or to record V1.

## Run it

Python 3.8 or later, offline, nothing is booted or installed.

| Want | Command (`PI` = this folder's `scripts/pair-inventory.py`) |
|---|---|
| both trees, V1 at the pinned commit | `python3 -I $PI --v1=<root> --v2=<root> [--pin=<sha>] --out=<new folder outside both trees>` |
| V1 as it stands on disk (uncommitted) | the same with `--live-v1`; the verdict stops at GO-UNVERIFIED |
| no V1 tree (solo) | `python3 -I $PI --v2=<root> --v1-inventory=<v2>/ai/migration/v1-inventory`; never GO |
| record V1 | `/migration-scan --record-v1-inventory` |
| check the engine | `--self-test`, `--list-lanes`, `--calibrate --v1=<pair> --v2=<pair>` |

The pin defaults to the ledger's `v1_commit_pinned`. `--lanes=I-ROUTES,I-AUTHZ` limits it. Lane keys and values: `references/lanes.md`. The record's format, `pair-map.tsv` and paths that do not join: `references/record-and-pair-map.md`.

**Exit**: 0 nothing differs, 1 candidates (not a failure), 2 bad usage, 3 self-test failed, 4 a lane is blocked, a reader did not load, or a file appeared in a tree. Rows go to stdout and `<out>/candidates.tsv`:

`CANDIDATE  lane  V1-ONLY|V2-ONLY|CHANGED  key  attr  v1  v2  v1_at  v2_at  tags  excerpt`

The ledger goes to stderr and `<out>/ledger.txt`. **Read it first**: a blocked lane, a prefix halt or an `uncalibrated` tag is settled before any row.

`scripts/compare-v1-wiring.sh` is `/compare-v1`'s opening step: it runs the engine once, then prints library versions, global guards, pipes and observers of both sides, tests that need V1, the ledger's state and the installed detectors.

The readers, so nobody edits one unknowingly: `scripts/lanes_laravel.py`, `scripts/lanes_supabase.py`, `scripts/lanes_node.py` (NestJS), and, all partial, `scripts/lanes_ruby.py`, `scripts/lanes_python.py`, `scripts/lanes_java.py`, `scripts/lanes_js.py`, `scripts/lanes_go.py`, which share `scripts/lanes_common.py`. Editing a reader makes recorded inventories stale.

## When a row counts

1. The lane is calibrated: Laravel or Supabase to NestJS runs a built-in pair first. Any other pair needs `--calibration-pair=<v1>,<v2>`: a few features the team knows are right, which must differ in nothing. Without one every row says `uncalibrated`.
2. The keys joined.
3. V1 was read at the pin, or from a fresh record.
4. Every listing ran. A search that failed makes the lane `blocked`, never "0 rows".

## A large difference

Thousands of rows are nearly always one cause.
1. Settle the ledger.
2. Group: `cut -f2,3,5 candidates.tsv | sort | uniq -c`, then by V1 module. One global guard, trim or observer missing in V2 is one finding with N sites.
3. Read guards, scopes, global rules, unique keys and stored enum values first; then money; then effects on write routes; then the rest.
4. Close a group only with one checked reason. Never bulk-close a write route, a guard or a money path.
5. What is left is `Live, unreviewed (k groups / n rows)` with the command that continues it.

## Output

The rows, and one line for each of the eleven lanes (I-ROUTES, I-AUTHZ, I-RULES, I-ENUM, I-ERR, I-SIDE, I-SCHED, I-SCOPE, I-SCHEMA, I-MONEY, I-CONF): `checked (v1 / v2 rows → V1-ONLY / V2-ONLY / CHANGED)`, `checked · partial`, `blocked (reason)`, `N/A (no such code on either side)`, `Unconfirmed-solo (k)`.

## Stops

- A row is not a finding: the detector that owns the class looks for the counterpart and refutes it (`../../../../snippets/refute-before-report.md`, `../../../../snippets/precedents/migration.md`).
- Self-test fails, or a blocked lane would be reported as checked: stop.
- It writes only under `--out`, refuses an `--out` inside a tree, and lists any file that appeared in either one: a hit stops the run.
- Never edit `pair-map.tsv` to quiet a lane. Never boot V1's framework in the audited tree: `php artisan route:list` and its like run only on the snapshot in the run folder, and only when asked.
