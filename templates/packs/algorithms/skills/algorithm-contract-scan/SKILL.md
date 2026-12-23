---
name: algorithm-contract-scan
description: "Use when results are sometimes wrong with no error: a search that misses, rows that vanish or reorder, a draw, shuffle or A/B split that is not fair, a nearby or delivery-area check that is off. Finds input that breaks what an algorithm assumes: order, unique keys, stable ties, fair random, map distances."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: algorithm-contract-scan

Every algorithm assumes something about its input and none checks it. When the data breaks the assumption, the answer is wrong and nothing throws. So each finding has two ends: what the algorithm needs, and the path that does not give it.

## Run it

`bash <this folder>/scripts/algorithm-contract-scan.sh <root> [code-root …]`

Group **N** feeds class **§N**; group 0 is context. Exit 1: a line says `rc=2`, and that class is `blocked`. Two things a search cannot see:

- **The other end is in another file.** Follow the collection back to its query, its sort, or the migration that holds the unique key.
- **Coordinates without a name:** `pos[0]`, `point.x`. When 0b shows a geo library or a spatial column, read every call into it.

Analyzers, which sorts are stable, and primitives per language: `references/lanes.md`. No shell: read each search, sort, `Map` built from rows, `random`, `%` on a hash, and every `lat` or `lng`, and ask § The classes.

## When it is a finding

1. **A production path runs it.**
2. **The bad input occurs:** unsorted data reaches the search; equal keys exist and their order shows; two rows share the key; the draw decides something people see; coordinates come in two conventions or cross ±180°.
3. **Nothing restores it:** a sort by the same key on that path, a stable sort or a total tie-break, a unique constraint in the same scope, a proven shuffle, an unsigned hash, a `::geography` cast, a check at the entry.
4. **The test fails first** (V599 to V607), or both ends are cited. Otherwise Unconfirmed, with the test written out.

**High:** saved data lost or given to the wrong record; a draw or bucket that decides money, eligibility or fairness; a distance or axis that decides delivery or price. **Medium:** wrong but visible, or a job. **Low:** one browser view, admin pages.

## The classes

### 1. Input that is not sorted as assumed (OC-1)
Binary search, `bisect`, `sortedIndex`, `groupby`, a merge of two cursors, compare-with-previous. For **every** path to here: the same key, the same direction, the same collation? A database `ORDER BY name` and a code-point compare differ. `Object.values(map)` is insertion order. A constant table that a test holds sorted is fine. V599.

```
BAD:   groupby(visits, key=day)            # rows arrive by id: one day becomes many groups
GOOD:  groupby(sorted(visits, key=day), key=day)
```

### 2. Ties in a sort that is not stable (OC-2)
Go `sort.Slice` and `slices.SortFunc`, .NET `List.Sort` and `Array.Sort`, Rust `sort_unstable*`, C++ `std::sort`, PHP below 8.0. Can keys be equal? Does the order of equals show: the first one wins, a second sort relies on the first, paging in memory, a list people compare? V600.

### 3. Two records, one key (OC-3)
`new Map(rows.map(r => [r.k, r]))`, `Object.fromEntries`, `keyBy`, `associateBy`, `ToDictionary`, `index_by`, a dict comprehension, `toMap` (it throws), a `TreeSet` or `SortedSet` whose comparator ties different items. Is the key unique: a constraint on the same columns in the same tenant, a `GROUP BY`, a check? Were the rows joined from two sources? Does the comparator agree with equality (`2.0` and `2.00`)? An index by primary key of one query is fine. V601.

```
BAD:   new Map(loans.map(l => [l.memberId, l]))     // a member's second loan replaces the first
GOOD:  Map.groupBy(loans, l => l.memberId)
```

### 4. A hand-written primitive (OC-4)
Is there one in the language or already installed? Walk it on 0, 1 and 2 items, the first, the last, a missing one. Does the range shrink on both branches (`lo = mid` with `mid` rounded down never ends)? Heap children at `2i+1` and `2i+2`? A polygon test on a vertex or a level edge? A loop that trims text is not a search. V602.

### 5. A shuffle that is not fair (RD-1)
`sort(() => Math.random() - 0.5)`, a random sort key, a swap index drawn from the whole array, or from `[0, i)`. What does the order decide? Demo data is fine. V603.

### 6. A draw with a wrong range or weight (RD-2)
`floor(random * (max - min)) + min` never gives max. `round(random * n)` gives the ends half as often. `% 6` on a random byte favours the low values. A generator made per call. Weights not summed, or zero. Compare with the written range. Jitter, screen keys and draft ids are fine. V604.

### 7. A bucket that moves or falls outside (RD-3)
`hashCode() % n` can be negative, and `Math.abs` does not save the smallest integer. Python `hash()` of a string changes per process (read the deploy for `PYTHONHASHSEED`). `hash % variants.length` moves most people when a variant is added. Must the choice stick? V604.

### 8. Distance on the wrong surface or unit (GE-1)
Straight-line maths on degrees; degrees into `sin` or `cos`; one earth radius in km, another in metres. In PostGIS, `ST_DWithin(geom, p, 5000)` on `geometry(Point, 4326)` means 5,000 **degrees**: read the column's type in the migration and any cast. A rough distance shown to a person is fine; a delivery radius or a fee is not. V605.

### 9. Latitude and longitude swapped (GE-2)
GeoJSON, PostGIS, Mapbox and Mongo take longitude first; Google and Leaflet take latitude first. Follow the pair hop by hop. V606.

### 10. Across the edge of the map (GE-3)
A box over ±180° has west greater than east, so `lng >= west && lng <= east` matches nothing. A bearing that passes 360. Can the area get there? When no area can, it is not a finding. V607.

## Owners

The comparator's own expression, float `==`, dates: code-quality `correctness-smell-scan` §4, §2, §6. A database `ORDER BY` on a tied key, deep `OFFSET`: database `query-shape-scan`; the spatial index `index-coverage-scan`. A guessable token, code or prize: security `sast-scan`. Speed of `ORDER BY random()`: performance. List them, tagged `(owner pack <x> not installed)` when so; do not grade.

Large results: group by key and query (OC-3), by the list searched (OC-1), by generator, by geo column; close a group with one cited constraint; read the top 20; the rest is `Live, unreviewed (k groups / n hits)`.

## Output

One line per finding, standing alone, opening with its full path:

```
src/library/loan-board.ts:22  §3 OC-3 high  new Map(loans.map(l => [l.memberId, l])) keeps one loan per member; no unique key on loans(member_id) (migrations/0004_loans.sql:8); GET /members/loans. V601: 2 in, 1 out. Fix: Map.groupBy. [report-with-fix]
```

`[report-with-fix]`: both ends cited, entry point traced, the test failed first. `[report-flagged]`: one link unproven, named, with the test that settles it. Then all ten classes: `checked (k → m)`, `N/A (reason)`, `blocked (reason)` or `Live, unreviewed (…)`.

## Stops

- Never fix with "sort it again to be safe", a retry or a wider tolerance: restore the assumption at its source.
- No finding without its line, both ends, the entry point and the fix.
- Refute with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/algorithms.md` (§ 18–28, § 34–35). Alone: a second pass, tagged `self-verified`.
