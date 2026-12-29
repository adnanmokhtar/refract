---
name: complexity-scan
description: "Finds what gets slow, hangs or crashes as data grows: lists searched inside loops, a copy at each step, all combinations built before a limit, recursion with no depth or cycle guard, loops that stall. Proved by counting operations, not by timing."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: complexity-scan

Fast on three test rows, minutes or never on real data. Read what bounds each collection, then count.

## Run it

`RUN=<folder outside the repo> bash <this folder>/scripts/complexity-scan.sh <root> [code-root …]`

Group **N** feeds class **§N**; group 0 is context. `rc=2` on a line: that class is `blocked`. For JS, TS and Python the answers are two tables made by `scripts/algo-sites.py`:

- `sites.tsv` (§1 to §5): each loop, both sizes, where each cap comes from, the product, a hint. `uncapped` and `over-budget` are open. `set`, `string`, `const-small`, `below-budget` close by group: open **one** cap per source and check it is enforced on every path that fills the list.
- `rec.tsv` (§7 to §10): `RC-n?`, `no-exit` and `read` are open; `guarded`, `json-tree`, `keyset` close once read.

They cannot see the type of an imported or destructured value (`array?`: read its declaration), two functions that call each other, or, in the other languages, a lookup more than 6 to 8 lines below its loop head.

Analyzer rules and fixes per language: `references/lanes.md`. No shell: read each loop, self-call, `while (true)` and `WITH RECURSIVE`.

## When it is a finding

1. **A production path runs it**, not a script, seed or test helper.
2. **Users or data set the size, depth or cycle.** Cite the cap on each side (a schema `.max(N)`, `limit:`, `.slice(0, N)`, a body limit), or that no entry point has one.
3. **Nothing on the path stops it.**
4. **The count shows it** (V590 to V598), or both ends of a missing cap are cited. Otherwise Unconfirmed, with the test written out.

Budget: `n ≤ 5e3` for `O(n²)`; about 1e6 steps (`n·m`) a request. **High:** a server path past the budget on a size a visitor or a customer sets, or anything that can hang or kill a shared worker. **Medium:** jobs, and logged-in requests capped above the budget. **Low:** one browser tab, admin pages. A cap above the budget lowers one step.

## The classes

- **§1 A list searched inside a loop (CX-1).** Also the list the loop itself fills (duplicates removed by scanning). Safe: the receiver is a set, a string or a small constant; `_.difference` hashes from 200 items. V590: lookups at N and 4N; 16 times is the fault, 4 times is fixed.
- **§2 A copy at each step (CX-2).** `{ ...acc, x }`, `[...acc, x]`, `all = all.concat(x)`, `sum(lists, [])`, string `+=` in Java, C# or Go, Ruby `inject` and Kotlin `fold` with `+`. `acc.concat(x)` is not a fix. Safe: Immer, Immutable.js, a JS string only appended to, a local CPython string. V591.
- **§3 The front of an array (CX-3).** `shift()`, `pop(0)`, `unshift`, `insert(0, …)`, `append([]T{x}, s...)`, on a queue that grows with the data: a graph frontier, an import buffer. Safe when a hard limit refuses the next item. V592.
- **§4 Work that never changes, repeated (CX-4).** A sort, set, compiled pattern or formatter made in the loop from things it does not change. Safe: Python's `re` cache, a JS regex literal. Built once per request is performance `request-path-scan` §8. V593.
- **§5 Two lists matched by nested loops (CX-5).** Also a `filter` inside a `map` over a second list. Both sides must grow. V590.
- **§6 All combinations, then the limit (CX-6).** Does building **stop** at the limit, or is the result measured after? V594.
- **§7 Depth set by input (RC-1).** A tree people build, or parsed JSON with no body limit. At the limit Node and Python throw, Java's error often goes uncaught, Go kills the process. Reachable with no login? V595, in a child process: measure the depth, never quote one.
- **§8 A walk that can meet a cycle (RC-2).** Can someone save a node as its own ancestor? Read what the parent update checks. A `cause` chain and an imported graph count; in SQL look for `CYCLE`, a path array or a depth column. Safe: a walk down from the root (`parent IS NULL`). V596.
- **§9 The same call again and again (RC-3).** Two self-calls that overlap, or a memo whose key leaves out an argument that changes the result. V597.
- **§10 A loop that can stand still (RC-4).** What strictly grows on each pass? A cursor with `>=`, or on a time that a whole page shares, returns the same page. An exit only on an empty page that new rows postpone; a float compared with `!=`. Safe: a loop that runs until shutdown. V598.

```
BAD:   while (true) { page = after(lastSeenAt); … lastSeenAt = page.at(-1).seenAt }
GOOD:  order by (seen_at, id), start strictly after both, stop when page.length < size
```

## Owners

Memory kept between requests: performance `memory-growth-scan`. A query per item: database `n-plus-one-scan`. ReDoS and an unlimited loop count from a request: security `injection-scan`. GraphQL depth: `@api-security-reviewer`. Retries: distributed-systems `retry-deadline-scan`. A wrong comparator or date: code-quality `correctness-smell-scan`. List them, tagged `(owner pack <x> not installed)` when so; do not grade. Without this pack, `request-path-scan` §11 grades CX-1 to CX-5.

Many rows: server roots first; group by file and receiver, and by cap source; read the top 20 groups; the rest is `Live, unreviewed (k groups / n rows)` with the command that continues.

## Output

One line per finding, standing alone, opening with its full path:

```
src/library/overdue-report.ts:31  §5 CX-5 medium  members.map(m => loans.filter(l => l.memberId === m.id)); 5,000 × 5,000 (MAX_ROWS, src/library/limits.ts:4) = 2.5e7, budget 1e6; GET /reports/overdue. V590 fails at 16×. Fix: Map.groupBy once. [report-with-fix]
```

`[report-with-fix]`: caps cited, entry point traced, the test failed first. `[report-flagged]`: one link unproven, named, with the test that settles it. Then all ten classes: `checked (k → m)`, `N/A (reason)`, `blocked (reason)` or `Live, unreviewed (…)`.

## Stops

- Never from a feeling, a model's opinion or one stopwatch run.
- Never fix with a cache, more replicas, a bigger stack or a timeout.
- Refute with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/algorithms.md` (§ 1–17, § 29–33). Alone: a second pass, tagged `self-verified`.
