# Precedents: Algorithms (complexity, recursion, ordering, randomness, distance, rounding, sketches)

The verifier opens this for an algorithms candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Algorithms. A match makes the candidate **Hardening**; the **Flips** evidence brings it back. Numbers
are stable.

**A wrong expression is code-quality's** (a comparator, a parse, a float `==`, a date step). **A wrong procedure is this pack's:** the fix is another data
structure, a cap, a visited set, a tie-break, a uniform draw, a compensated sum. A query per element is database's; a slow regex or a guessable token is security's.

## The claim, restated

> Under **[the size, depth, order or magnitude really reached, with the cap that bounds it at file:line, or `UNCAPPED`]**, **[the entry point]** running
> **[file:line]** **[does n·m work / recurses n deep / searches unsorted input / draws unevenly / loses digits]** where **[the budget or contract]** allows
> **[the bound]**, proven by **[the oracle]**.

**Print the cap arithmetic:** `n_max × m_max` against the budget (about 1e6 per request). A cap nobody cited is Unconfirmed. A cap above the budget lowers severity
one step; it does not refute. A model's opinion of a complexity class is not evidence: count operations at N and 4N, or inject the depth, the cycle or the draw.

## Complexity

1. **Bounded n** under the budget is clear. Flips: one path fills the collection uncapped, or the tick rate multiplies it.
2. **A `Set` or `Map` built once outside the loop** is the fix. 3. **lodash `_.difference` hashes at 200 items or more;** the `With` forms stay quadratic.
4. **JS `s += x`** is near-linear unless the string is read each turn. 5. **CPython `+=`** only on a local. 6. **Java `+`** is fine outside a loop.
7. **Immer and Immutable.js** make "copy in reduce" cheap: read the library. 8. **A capped FIFO may `shift()`.** 9. **`re.compile` is cached;** `new RegExp(str)` in a loop is the fault.
10. **Go, Rust, RE2 regexes are linear.** 11. **Hash flooding** is handled by the platform, except a custom hash.
29. **One side of 50 or fewer** is linear. Flips: the "constant" is a tenant's own list. 30. **An ORM `find` in a loop** is N+1, not a scan. 31. **A generator stopped at the cap** is fine; filtering after full generation is not.

## Recursion and termination

12. **Parsed JSON cannot cycle,** and the body limit bounds its depth. Flips: no limit, Go (overflow kills the process), or an open route whose error kills the worker.
13. **A walker with a depth cap and an ancestor set** is right. 14. **A walk down from the root of a parent map** cannot loop.
15. **Keyset loops on a unique key with strict `>`** end. Flips: a non-unique cursor, `>=`, or an exit that needs an empty page.
16. **Memoised recursion** is fine. 17. **Trusted trees with an enforced depth** are fine. 32. **A loop meant to run until shutdown** is fine. 33. **Recursion with a counted bound** is fine.

## Ordering and keys

18. **JS, Python and Java object sorts are stable.** 19. **An unstable sort on unique keys** has no ties. 20. **A Map keyed by a unique column in the same tenant** loses nothing.
28. **`.sort()` on machine keys** is meant. 34. **A binary search over a constant table sorted in source** is fine when a test pins the order.

## Randomness

21. **`Math.random()` for jitter, animation, React keys** is no draw. 22. **A random sort in seed data** is fine. 23. **`crypto.randomInt` and a good hash `% n`** are even; a signed `hashCode()` and Python's salted `hash()` are not.

## Distance

24. **Leaflet is `[lat, lng]`;** GeoJSON, PostGIS and Mapbox are longitude first. 25. **`ST_DWithin` in a metric projection or `::geography`** is metric.
26. **Haversine** is fine for display. Flips: a stated tolerance below its error (about 0.5%). 35. **A service area that cannot cross 180°** needs no split.

## Rounding and sketches

36. **`np.sum`, `math.fsum`, `fmean`** are compensated. 37. **Integer minor units** are exact. 38. **float32 in inference with a tolerance** is a choice. Flips: it is summed into a reported total.
39. **A sketch whose positives are checked at the source** is right. 40. **"About 1.2M"** is fine; billing or a quota on it is not.

27. **A repo with its own fuzz harness** gets its tests there; add no second library.

## Do not dismiss with

"It is capped" (at what, on every path, under the budget?) · "the tests pass" (with 3 items) · "JSON cannot cycle" (or an object graph with parents?) · "the draw looks random" (run the
chi-square with a fixed seed) · "haversine is close enough" (is it haversine, or Euclid on degrees?).
