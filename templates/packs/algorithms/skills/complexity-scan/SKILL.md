---
name: complexity-scan
description: "Use when asked what gets slow, hangs or crashes as data grows, or whether code is quadratic. Finds lists searched inside loops, copies per step, work repeated in a loop, all combinations built before a limit, recursion with no depth or cycle guard, loops that can stall. Proved by counting operations."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: complexity-scan

Fast on three test rows, minutes or never on real data. Read what bounds each collection, then count.

## Run it

`RUN=<folder outside the repo> bash <this folder>/scripts/complexity-scan.sh <root> [code-root …]`

Group **N** feeds class **§N**; group 0 is context. Exit 1: a line says `rc=2`, and that class is `blocked`. For JS, TS and Python the answers are two tables made by `scripts/algo-sites.py`:

- `sites.tsv` (§1 to §5): each loop, both sizes, where each cap comes from, the product, and a hint. `uncapped` and `over-budget` are open. `set`, `string`, `const-small`, `below-budget` close by group: open **one** cap per source, check it is real and enforced on every path that fills the list, and cite it.
- `rec.tsv` (§7 to §10): `RC-n?`, `no-exit` and `read` are open; `guarded`, `json-tree`, `keyset` close once read.

What they cannot see: the type of an imported or destructured value (`array?`: read its declaration); two functions that call each other; in Go, Java, C#, Ruby, PHP and Rust, a lookup more than 6 to 8 lines below its loop head (read the whole function).

Analyzer rules and fixes per language: `references/lanes.md`. No shell: read each loop, each self-call, each `while (true)` and each `WITH RECURSIVE`, and ask § The classes.

## When it is a finding

1. **A production path runs it.** Not a script, seed, benchmark or test helper.
2. **Users or data set the size, depth or cycle.** Cite the cap on each side (a schema `.max(N)`, `limit:`, `Math.min`, `.slice(0, N)`, a constant, a body limit), or that no entry point has one.
3. **Nothing on the path stops it:** an index built once, a memo, a depth limit and a visited set, a unique cursor with strict `>`, a limit applied before building.
4. **The count shows it** (V590 to V598), or both ends of a missing cap are cited. Otherwise Unconfirmed, with the test written out.

Budget: `n ≤ 5e3` for `O(n²)`; about 1e6 steps (`n·m`) a request. **High:** a server path past the budget on a size a visitor or a customer sets, or anything that can hang or kill a shared worker. **Medium:** jobs, and logged-in requests capped above the budget. **Low:** one browser tab, admin pages. A cap above the budget lowers one step.

## The classes

### 1. A list searched inside a loop (CX-1)
What bounds each side? Is the receiver a list, or a set, a string, a small constant? Does the loop also fill it (remove duplicates by scanning)? Is it per request, per job, per frame? Some libraries already hash (`_.difference` from 200 items). V590: count lookups at N and 4N; about 16 times is the fault, 4 times is fixed.

```
BAD:   loans.filter(l => ids.includes(l.id))
GOOD:  const wanted = new Set(ids); loans.filter(l => wanted.has(l.id))
```

### 2. A copy at each step (CX-2)
`{ ...acc, x }` and `[...acc, x]` in a reduce, `out = [...out, x]` in a loop, `all = all.concat(x)`, `acc + [r]`, `sum(lists, [])`, string `+=` in Java, C# or Go, Ruby `inject` with `+`, Kotlin `fold` with `+`. `acc.concat(x)` is not a fix. Fine: Immer or Immutable.js, a JS string only appended to, a local CPython string. V591.

### 3. The front of an array (CX-3)
`shift()`, `pop(0)`, `remove(0)`, `RemoveAt(0)`, `unshift`, `insert(0, …)`, `append([]T{x}, s...)`. Does the queue grow with the data (a graph frontier, an import buffer), or does a hard limit refuse the next item? V592.

### 4. Work that never changes, repeated (CX-4)
A sort, `new Set`, `new RegExp`, `Pattern.compile`, `regexp.MustCompile`, a formatter, inside a loop, from things the loop does not change. Does it really not depend on the loop variable? Python's `re` cache and a JS regex literal are fine. Built once per request is performance `request-path-scan` §8. V593.

### 5. Two lists matched by nested loops (CX-5)
A `for` in a `for` with an equality; a `filter` inside a `map` over a second list. Do both sides grow? V590.

### 6. All combinations, then the limit (CX-6)
Where is the limit, and does building stop at it, or is the result measured after? What bounds the number of factors and the size of each? V594.

### 7. Depth set by input (RC-1)
Where does depth come from: a tree people build, parsed JSON (a body limit bounds it), a trusted syntax tree? What happens at the limit: Node and Python throw, Java's error often goes uncaught, Go kills the process. Can it be reached with no login? V595, in a child process; measure the depth, never quote one.

### 8. A walk that can meet a cycle (RC-2)
Can someone save a node as its own ancestor? Read what the parent update checks. A `cause` chain, an imported graph? For SQL: is there `CYCLE`, a path array or a depth column? Safe: a walk down from the root (`parent IS NULL`), a key that only increases. V596.

```
BAD:   const root = u => u.manager ? root(u.manager) : u        // manager is editable
GOOD:  carry a visited set and a depth limit, or refuse the cycle when it is saved
```

### 9. The same call again and again (RC-3)
Two self-calls that overlap. Is n large or a small constant? Does the memo's key hold every argument that changes the result? V597.

### 10. A loop that can stand still (RC-4)
What strictly grows on each pass? Is the cursor unique? With `>=` or a time shared by a whole page it returns the same page. Is the only exit an empty page that new rows postpone? A float compared with `!=`? Fine: a loop that runs until shutdown, counted retries, Euclid. V598.

```
BAD:   while (true) { page = after(lastSeenAt); … lastSeenAt = page.at(-1).seenAt }
GOOD:  order by (seen_at, id), start strictly after both, stop when page.length < size
```

## Owners

Memory kept between requests: performance `memory-growth-scan`. A query per item: database `n-plus-one-scan`. ReDoS and an unlimited loop count from a request: security `injection-scan`. GraphQL depth: `@api-security-reviewer`. Retries: distributed-systems `retry-deadline-scan`. A wrong comparator or date: code-quality `correctness-smell-scan`. List them, tagged `(owner pack <x> not installed)` when so; do not grade. Without this pack, `request-path-scan` §11 grades CX-1 to CX-5.

Large results: server roots first, browser last; group by file and receiver, and by cap source; read the top 20 groups; the rest is `Live, unreviewed (k groups / n rows)` with the command that continues.

## Output

One line per finding, standing alone, opening with its full path:

```
src/library/overdue-report.ts:31  §5 CX-5 medium  members.map(m => loans.filter(l => l.memberId === m.id)); 5,000 × 5,000 (MAX_ROWS, src/library/limits.ts:4) = 2.5e7, budget 1e6; GET /reports/overdue. V590 fails at 16×. Fix: Map.groupBy once. [report-with-fix]
```

`[report-with-fix]`: caps cited, entry point traced, the test failed first. `[report-flagged]`: one link unproven, named, with the test that settles it. Then all ten classes: `checked (k → m)`, `N/A (reason)`, `blocked (reason)` or `Live, unreviewed (…)`.

## Stops

- Never state a class from reading alone or from a model. Never one stopwatch run.
- Never fix with a cache, more replicas, a bigger stack or a timeout.
- No finding without its line, the cap on each side or its absence, the entry point and the fix.
- Refute with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/algorithms.md` (§ 1–17, § 29–33). Alone: a second pass, tagged `self-verified`.
