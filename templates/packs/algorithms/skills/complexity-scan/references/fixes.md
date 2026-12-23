# The fix for each class

Read by `/design-algorithm --from-audit`. `cs` = `complexity-scan`, `ac` = `algorithm-contract-scan`, `ns` = `numeric-stability-scan`. **STOP** = ask first.

| Class | Detector | Oracle | Fix at the root, and what is not a fix |
|---|---|---|---|
| CX-1, CX-5 lookup or join per item | cs §1, §5 | V590 | a `Set`, `Map` or dict built once outside the loop; `Map.groupBy`, `groupingBy` for a join. Not a cache or a smaller page |
| CX-2 copy per step | cs §2 | V591 | change a local value: `push`, assignment, `append`, `StringBuilder`, `strings.Builder`, `"".join`. Not `acc.concat(x)`: the same copy |
| CX-3 front of an array | cs §3 | V592 | a head index, `collections.deque`, `ArrayDeque`, `Queue<T>`, a ring buffer |
| CX-4 work that never changes | cs §4 | V593 | build it once above the loop |
| CX-6 combinations | cs §6 | V594 | generate lazily and stop at the limit + 1, or refuse when the product of the sizes passes it; the same constant as the limit. STOP: refuses public input |
| RC-1 depth from input | cs §7 | V595 | a depth limit where the input enters, with a typed refusal, or an explicit stack. Not a bigger stack or `setrecursionlimit`. STOP on a public payload |
| RC-2 cycle | cs §8 | V596 | a visited set and a depth limit; `CYCLE … SET` or a depth column in SQL (a view: `/add-migration`); refuse the cycle when the parent is saved |
| RC-3 repeated self-calls | cs §9 | V597 | a memo keyed on every argument (`functools.cache`, a `Map`), or a table filled in order |
| RC-4 stalled loop | cs §10 | V598 | a unique or composite cursor with strict `>`, exit on a short page; an iteration limit; whole-number steps in place of a float `!=` |
| OC-1 unsorted input | ac §1 | V599 | one sort by the same key, direction and collation on the path to the search, or keep order on insert |
| OC-2 ties move | ac §2 | V600 | `sort.SliceStable`, `slices.SortStableFunc`, `OrderBy().ThenBy()`, `sort_by`, `std::stable_sort`, or a tie-break on a unique key. STOP: visible order |
| OC-3 rows collapse | ac §3 | V601 | group instead of index; a comparator that ties only equal items (`thenComparing(id)`); a unique constraint (STOP, `/add-migration`) |
| OC-4 hand-written primitive | ac §4 | V602 | the standard or an installed library's; keep the hand-written one only with the comparison test green |
| RD-1 unfair shuffle | ac §5 | V603 | `lodash.shuffle`, `random.shuffle`, `Collections.shuffle`, `rand.Shuffle`; a secure generator when a prize is at stake (security decides). STOP: who wins |
| RD-2 range, weight | ac §6 | V604 | `crypto.randomInt(min, max + 1)`, `nextInt(bound)`, rejection sampling, `random.choices(weights=)`, one generator per process. STOP: who wins |
| RD-3 bucket | ac §7 | V604 | a stable unsigned hash (SHA-256 prefix, murmur, xxhash) with `Math.floorMod`; rendezvous or consistent hashing when n changes. STOP: moves people |
| GE-1 distance | ac §8 | V605 | haversine in radians with one earth radius in metres, `::geography`, `ST_DistanceSphere`, or a metric SRID. STOP when a billed distance changes |
| GE-2 axis order | ac §9 | V606 | longitude first at each such boundary, one mapper at a latitude-first one, a check that latitude is within 90. STOP for stored data |
| GE-3 wrap-around | ac §10 | V607 | split the box at ±180°, or `lng >= west OR lng <= east` when east < west; normalise to [−180, 180) and [0, 360) |
| NS-1 to NS-4 float error | ns §1–§4 | V608 | `math.fsum`, pairwise `np.sum`, Kahan · Welford or `np.var`, `expm1`, `log1p` · `logsumexp`, max shift · `lstsq`, QR, `solve` with `cond` read · an iteration limit. STOP when a reported number changes |
| NS-5 fast-math | ns §5 | V609 | take the flag off the build that ships numeric code, or keep it to code with no NaN check or careful sum |
| SL-1, SL-2 sketch | ns §6, §7 | V609 | state n and the error when it is made (`BF.RESERVE key p n`); check every "yes" that decides money, a send or a quota at the source |
