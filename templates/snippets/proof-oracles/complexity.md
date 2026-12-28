# Proof oracles: algorithms, growth, recursion and loops

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**Count, do not time.** A counter in the comparator, the lookup, the copy or the self-call decides; V35's time ratio is the fallback. Family **O** is an operation count at N and 4N, **A** adversarial input, **P** a property or a comparison with brute force, **D** a distribution, **R** reference values, **S** a static fact with both ends.

- Call the project's own function, with the cap read from the config the code reads.
- Use its property library first. Pin and print the seed, keep shrinking on, report the shrunk input.
- Measure stack depth on the project's runtime, never quote it.

Settled questions: [`../precedents/algorithms.md`](../precedents/algorithms.md).

## Harnesses

- **The candidate table** (CX and RC rows): `python3 -I -B .claude/skills/complexity-scan/scripts/algo-sites.py
  --repo=. --roots=<roots> --tsv` (exit 0 scanned, 1 usage, 2 blocked) prints each site with its
  caps and `n_max × m_max`; `--recursion` adds the self-call and loop-progress rows; `--self-test`
  covers the scanner. Re-check a fix with the same command: the row is gone, or its hint became `set`,
  `const-small` or `below-budget` with the new cap cited.
- **Operation counters** (V590–V593, V597): wrap the inner primitive for the test only (a `Proxy` or
  subclass counting `includes`/`has`, `__contains__`, a counting comparator, a spy on `sort` or the
  constructor, a memo-wrapped self-call). Assert the ratio at N and 4N (`≤ 5×` linear, `≥ 12×` quadratic),
  never an absolute count.
- **Depth and cycle builders** (V595, V596): a string builder for JSON (`'['.repeat(d) + ']'.repeat(d)`),
  Hypothesis `st.recursive`, fast-check `fc.letrec`; a parent pointer assigned after construction; for
  SQL, a scratch database with the migration applied and a cycle inserted. Run the bomb in a child process
  at the default stack size and recursion limit, so a fatal overflow fails the test and not the runner.

## Class variants

### V590. Lookup count (`complexity-scan` §1, §5)

- **Proof**: a counter on the inner lookup or compare at N and 4N, both sides scaled: N×M before (16×), N+M after (4×)
- a linear lookup inside a loop or per-element callback, in any language's form; the ones missed: `[...set].includes`, `Array.from(set).includes`, `Object.values(o).includes`, `x in d.values()`; lodash `_.differenceWith` / `_.intersectionWith` / `_.uniqWith`; `.filter(…)[0]` and `.filter(…).length`; a `filter` inside a `map` over a second collection (a group-by by scan)
- pass: the lookup count grows ~4×; a side capped at ≤ 50 is the control (`precedents/algorithms.md` § 29)

### V591. Copy count (`complexity-scan` §2)

- **Proof**: elements copied (a counter, or bytes allocated) at N and 4N: ~16× before, ~4× after; V35 as fallback
- `{...acc}` / `[...acc, x]` in `reduce` or a loop; **`acc.concat(x)`** (the non-fix neither lint rule flags); `Object.assign({}, acc, …)`; Python `acc + [x]`, `{**acc}`, `sum(lists, [])`, tuple `+=`; Ruby non-bang `merge` in `inject`; Kotlin `fold` with `+`; C# `Concat().ToList()`; string `+=` or prepend in Java, C#, Go and on a Python attribute
- pass: copies grow ~4×; an append-only JS string (V8 ropes) and a local CPython `str +=` are the controls (§ 4, § 5)

### V592. Per-operation cost (`complexity-scan` §3)

- **Proof**: operations per element flat across container sizes 1e3 → 1e5 (≤ 2×) after; ≥ 50× before
- an insert or remove at the front or middle of an array-backed list in a loop: `shift` / `unshift` / `splice(i, 1)`; Python `pop(0)`, `insert(0, …)`, `list.remove(x)`; `ArrayList.remove(0)`; C# `RemoveAt(0)`; Go `append([]T{x}, s...)`
- pass: as the proof (a deque, a ring buffer, a head index); a FIFO capped by `maxWaiting` is the control (§ 8)

### V593. Invariant spy (`complexity-scan` §4)

- **Proof**: the invariant work (sort, clone, parse, `Set` build, `RegExp`) runs once per call, not once per iteration
- `sort()[0]` for a min; a deep clone of an outer value; `new Set(arr)` or `Object.keys(o)` rebuilt per iteration or in a loop condition; a compiled regex, `DateTimeFormatter.ofPattern`, `new SimpleDateFormat` or `Intl.*Format` built per iteration
- pass: the spy counts one call per invocation; a CPython `re.compile` and a JS regex literal are the controls (§ 9)

### V594. Cap + 1 (`complexity-scan` §6)

- Cartesian products (nested generators, `itertools.product`, `flatMap` chains), power sets, permutations, all pairs; generation that is filtered after it completes
- pass: the generator stops at the downstream cap + 1 and the caller refuses, or the input that would exceed it is refused at the boundary; the downstream limit and the generator's cap are the same constant

### V595. Depth bomb (`complexity-scan` §7)

- **Proof**: nesting 10^4, 10^5 and the parser's maximum: a typed refusal (400 / validation error) or an iterative success; no stack overflow error of any kind; the process is alive
- direct and mutual recursion; recursion through callbacks (`children.map(render)`); recursive generators (`yield*`); revivers and `toJSON`; `deepcopy` / `structuredClone` of a user-depth object; a recursive validator, serializer, sanitizer or comment-thread renderer
- pass: a typed refusal at the boundary that accepts the input, or an explicit stack that survives 10^5 levels; parsed JSON under a body limit with a global error filter is the control (§ 12)

### V596. Cycle injection (`complexity-scan` §8)

- every walker over `parent` / `children` / `edges` / `refs` / `cause` / `next`; an editable parent pointer (a category tree, an org chart, a referral chain); an imported graph; a recursive CTE with no `CYCLE` clause (PostgreSQL ≥ 14), path array or depth column
- pass: termination within K steps with a cycle error or a skip; a root-down walk of a parent map is the control (§ 14)

### V597. Self-call count (`complexity-scan` §9)

- every recursive function with ≥ 2 self-calls on overlapping subproblems; backtracking without pruning on a user-sized n; a memo keyed on part of the argument tuple
- pass: calls grow about linearly in n after the memo; a memo keyed on the full argument tuple is the control (§ 16)

### V598. Stalled progress (`complexity-scan` §10)

- a cursor loop on a non-unique column (`created_at`) or compared with `>=`; an exit that waits for an empty page; a float step compared with `!=`; a worklist that re-enqueues without a visited set; a fixpoint (`do … while (changed)`) with no monotone measure
- pass: ≤ K iterations with every row read exactly once under tied keys and a concurrent insert; a unique cursor with strict `>` and a short-page exit is the control (§ 15); a process-lifetime loop is out of scope (§ 32)
