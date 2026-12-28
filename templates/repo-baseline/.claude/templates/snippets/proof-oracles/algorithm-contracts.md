# Proof oracles: algorithms, search, sort, keys and randomness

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
- **Property and differential** (V599–V602): generated inputs include the empty input, one element,
  all-equal keys, sorted, reverse-sorted, collation-sensitive strings (`'a'` against `'B'` changes order
  between code points and a locale), and the cap's maximum.
- **Distribution** (V603, V604): a seeded PRNG injected where the code draws, counts per cell, the
  chi-square against the critical value stated in the test; an RNG stub returning 0 and `1 - 2 ** -53`
  for the range ends.

## Class variants

### V599. Differential search (`algorithm-contract-scan` §1)

- **Proof**: the fast path equals a linear scan or a full sort on generated inputs that include unsorted, reverse-sorted, duplicate and collation-sensitive keys
- a binary search, `_.sortedIndex`, `itertools.groupby`, a hand merge of two cursors or an adjacent dedupe, over data sorted by a different key, direction or collation (database collation against code-point compare) on **any** path that reaches it
- pass: as the proof, or a sort by the same key added on every path; a constant table asserted sorted is the control (§ 34)

### V600. Tie order (`algorithm-contract-scan` §2)

- **Proof**: records with equal keys keep their input order (stable), or the tie-break yields one total order across 100 shuffles of the input
- unstable: Go `sort.Slice` / `sort.Sort` / `slices.SortFunc`; C# `List.Sort` / `Array.Sort`; Rust `sort_unstable*`; C++ `std::sort`; PHP < 8.0 `usort`. It matters in a multi-pass sort, a "first wins" after a sort, in-memory paging of a sorted list
- pass: `sort.SliceStable` / `slices.SortStableFunc` / `OrderBy().ThenBy()` / `sort_by` / `std::stable_sort`, or an explicit total tie-break; unique keys and a stable runtime are the controls (§ 18, § 19)

### V601. No collapse (`algorithm-contract-scan` §3)

- a map keyed by a field that repeats (`new Map(rows.map(…))`, `Object.fromEntries`, `keyBy`, a dict comprehension; `Collectors.toMap` throws unless given a merge function); a sorted set or map (`TreeSet`, `SortedDictionary`, `std::set`) whose comparator ties distinct elements (`BigDecimal` 2.0 and 2.00 under `compareTo`, case-insensitive names)
- pass: size equals the distinct count, or duplicates are grouped or refused; a unique constraint in the same tenant scope is the static control (§ 20)

### V602. Differential primitive (`algorithm-contract-scan` §4)

- hand-rolled binary search (`lo <= hi`, the midpoint, the shrink step), quicksort or merge sort, a heap's index arithmetic, an LRU's eviction order, a point-in-polygon ray cast on vertices and edges
- pass: equal to the stdlib or library primitive on 10k generated inputs, or replaced by it

### V603. Permutation frequency (`algorithm-contract-scan` §5)

- **Proof**: n = 4, 240k shuffles with a fixed seed: the chi-square over the 24 permutations is below the p = 0.001 critical value for 23 degrees of freedom (49.73)
- `sort(() => Math.random() - 0.5)`; a swap loop drawing `j` from `[0, n)` on every step (n^n outcomes); `j < i` (Sattolo: no fixed points); `ORDER BY random()` used as a shuffle (its cost is performance's)
- pass: a vetted Fisher–Yates (`lodash.shuffle`, `random.shuffle`, `Collections.shuffle`, `rand.Shuffle`) or a loop drawing `j` from `[0, i]`; demo or seed data is the control (§ 22)

### V604. Range and bucket coverage (`algorithm-contract-scan` §6, §7)

- **Proof**: an RNG stub at 0 and 1 − 2^-53 reaches exactly the specified min and max; a bucket chi-square; negative and `MIN_VALUE` hashes land in [0, n); adding a bucket moves ≤ 1/(n+1) of sticky keys when assignment must stick; Python `hash()` buckets are equal across two processes with different `PYTHONHASHSEED`
- `Math.floor(Math.random() * (max - min)) + min` excludes `max`; `Math.round(Math.random() * n)` half-weights the ends; `rand() % n` and `bytes[0] % n` are biased; `random.randint` includes its upper bound, `randrange` does not; cumulative-weight `<` against `<=`, zero or unnormalised weights; an RNG constructed per call
- `Math.abs(hashCode()) % n` stays negative for `MIN_VALUE`; Python `hash(x) % n` is salted per process; `% n` assignment that must stick when n changes
- pass: both range ends reachable and buckets uniform; `crypto.randomInt`, an unsigned murmur/xxhash/SHA-256 and `Math.floorMod` are the controls (§ 23); rendezvous or consistent hashing when n changes
