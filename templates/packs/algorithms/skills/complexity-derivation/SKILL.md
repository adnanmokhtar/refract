---
name: complexity-derivation
description: "Use when asked for the big-O, time or space cost of a function, query or design. Derives it from the code: loops, recursion, amortized and expected cost, memory, each with its source. Not for measured speed."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: complexity-derivation

Turn code or a design into a time and space bound that can be checked. It gives growth, not milliseconds, and it does not look for faults.

## Steps

1. **Name the variables.** What are `n`, `m`, `k`, `V`, `E` in this input? Not known: stop and ask what grows.
2. **Cost each call.** The commonest error is here.

| Call | Cost |
|---|---|
| hash get, put | O(1) expected, O(n) worst |
| balanced tree, heap push or pop | O(log n) |
| array index, append | O(1), append amortized |
| `indexOf`, `includes`, `find`, `in list` | O(n) |
| `shift`, insert at the front, slice, spread | O(n) |
| sort | O(n log n) |
| a function you do not know | read it, or keep it as `C`: O(n·C). Never assume O(1) |

3. **Combine.** One after another: the largest. A loop: passes × body. Nested over growing lists: the product; an inner loop bounded by the outer index is still O(n²). A bound that halves: O(log n).
4. **Recursion.** Write `T(n) = a·T(n/b) + f(n)` and compare `f(n)` with `n^(log_b a)`: `2T(n/2)+O(n)` is O(n log n), `2T(n/2)+O(1)` is O(n), `T(n/2)+O(1)` is O(log n). Uneven or subtracting splits: draw the tree. `T(n-1)+O(n)` is O(n²); `2T(n-1)+O(1)` is O(2ⁿ).
5. **Amortized** (growing arrays, union-find, a stack where each item enters and leaves once): total work divided by operations. Give the worst single operation too when it differs.
6. **Expected and worst** for hashing and random pivots: both. Keys a stranger chooses can force the worst.
7. **Space:** the most memory live at one time, plus recursion depth, plus hidden copies. A recursion that copies its shrinking half holds O(n) at its peak; one that copies the whole input at each level holds O(n log n). An immutable update costs the size of the structure.
8. **Simplify.** Keep the largest term, say which case it is, and attach the source. When the shape of the data changes the answer (a balanced or a skewed tree, an early exit), give both.

## Output

```
<scope/fn>:
  time:  O(<derived>)  [worst | amortized | expected]   ← from: <loops / recurrence / argument, path:line>
  space: O(<derived>)                                    ← from: <peak + depth + copies>
  variables: n = <...>, k = <...>
  notes: <gap between cases · hostile input · assumption>
```

A bound with no `← from:` is not an answer. Asked for speed instead of growth: say so, and point to `@performance-optimizer`. The proof that code really grows this way is an operation count at N and 4N (`complexity-scan`, V590 to V598).
