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
  covers the scanner. The fix's re-check is the same command on the patched tree: the row disappears,
  or its hint becomes `set`, `const-small` or `below-budget` with the new cap cited.
- **Property and differential** (V599–V602): the project's library or fuzzer; generated inputs
  include the empty input, one element, all-equal keys, sorted, reverse-sorted and collation-sensitive
  strings (`'a' < 'B'` under code-point order, `'B' < 'a'`… under a locale), and the cap's maximum.
- **Distribution** (V603, V604): a seeded PRNG injected where the code draws (`Math.random` stubbed
  through an injected `rng`, `random.Random(seed)`, `new Random(seed)`), counts per cell, and the
  chi-square against the critical value stated in the test; an RNG stub returning 0 and
  `1 - 2 ** -53` for the range ends.

## Class variants

### V599. Differential search (`algorithm-contract-scan` §1)

- **Proof**: the fast path (binary search, `bisect`, `groupby`, a merge) equals a linear scan or a full sort on generated inputs that include unsorted, reverse-sorted, duplicate and collation-sensitive keys
- `binarySearch` / `bisect` / `sort.Search` / `slices.BinarySearch` / `_.sortedIndex` / `itertools.groupby` / a hand merge of two cursors / adjacent dedupe; data sorted by a different key, direction or collation (database collation vs code-point compare) on any path that reaches it
- pass: equal to the linear scan on unsorted, reverse-sorted and duplicate inputs, or a sort by the same key added on every path; a constant table asserted sorted is the control (§ 34)

### V600. Tie order (`algorithm-contract-scan` §2)

- **Proof**: records with equal keys keep their input order (stable), or the tie-break yields one total order across 100 shuffles of the input
- Go `sort.Slice` / `sort.Sort` / `slices.SortFunc`; C# `List.Sort` / `Array.Sort`; Rust `sort_unstable*`; C++ `std::sort`; PHP < 8.0 `usort`; a multi-pass sort, a "first wins" after a sort, in-memory paging of a sorted list
- pass: `sort.SliceStable` / `slices.SortStableFunc` / `OrderBy().ThenBy()` / `sort_by` / `std::stable_sort`, or an explicit total tie-break; unique keys and a stable runtime are the controls (§ 18, § 19)

### V601. No collapse (`algorithm-contract-scan` §3)

- `new Map(rows.map(r => [r.k, r]))`, `Object.fromEntries`, `keyBy`, `Collectors.toMap` (which throws on duplicates unless given a merge function), dict comprehensions keyed by a field; `TreeSet` / `TreeMap` / `SortedSet` / `SortedDictionary` / `std::set` with a comparator that ties distinct elements (`BigDecimal` 2.0 vs 2.00 under `compareTo`, case-insensitive names)
- pass: size equals the distinct count, or duplicates are grouped or refused; a unique constraint in the same tenant scope is the static control (§ 20)

### V602. Differential primitive (`algorithm-contract-scan` §4)

- hand-rolled binary search (`lo <= hi`, the midpoint, the shrink step), quicksort or merge sort, a heap's index arithmetic, an LRU's eviction order, a point-in-polygon ray cast on vertices and edges
- pass: equal to the stdlib or library primitive on 10k generated inputs, or replaced by it

### V603. Permutation frequency (`algorithm-contract-scan` §5)

- **Proof**: n = 4, 240k shuffles with a fixed seed: the chi-square over the 24 permutations is below the p = 0.001 critical value for 23 degrees of freedom (49.73)
- `sort(() => Math.random() - 0.5)` and its variants; a swap loop drawing `j` from `[0, n)` on every step (n^n outcomes); `j < i` (Sattolo: no fixed points); `ORDER BY random()` used as a shuffle (its cost is performance's)
- pass: a vetted Fisher–Yates (`lodash.shuffle`, `random.shuffle`, `Collections.shuffle`, `rand.Shuffle`) or a loop drawing `j` from `[0, i]`; demo or seed data is the control (§ 22)

### V604. Range and bucket coverage (`algorithm-contract-scan` §6, §7)

- **Proof**: an RNG stub at 0 and 1 − 2^-53 reaches exactly the specified min and max; a bucket chi-square; negative and `MIN_VALUE` hashes land in [0, n); adding a bucket moves ≤ 1/(n+1) of sticky keys when assignment must stick; Python `hash()` buckets are equal across two processes with different `PYTHONHASHSEED`
- `Math.floor(Math.random() * (max - min)) + min` (excludes `max`); `Math.round(Math.random() * n)` (half-weights the ends); `rand() % n`, `bytes[0] % n` (modulo bias); `(int)(r.nextDouble() * n)`; `random.randint` vs `randrange` bounds; cumulative-weight `<` vs `<=`, zero or unnormalised weights; an RNG constructed per call; `hashCode() % n`, `Math.abs(hashCode()) % n` (`MIN_VALUE` stays negative); Python `hash(x) % n` (salted per process); `% n` assignment that must stick when n changes
- pass: both range ends reachable and buckets uniform; `crypto.randomInt`, an unsigned murmur/xxhash/SHA-256 and `Math.floorMod` are the controls (§ 23); rendezvous or consistent hashing when n changes
