---
name: complexity-derivation
description: "Works out the big-O, time and space, of a function, query or design from its code: loops, recursion, amortized and expected cost, memory, each with its source line. Not for measured speed (@performance-optimizer) or finding faults (complexity-scan)."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: complexity-derivation

A bound somebody can check: growth, not milliseconds.

- **Name what grows** (`n`, `m`, `k`, `V`, `E`) in this input. Not known: stop and ask.
- **Cost every call.** The commonest error is a call taken as O(1): `includes`, `find`, `in list`, `shift`, a slice, a spread are O(n). A function you do not know: read it, or keep it as `C` in O(n·C).
- An inner loop bounded by the outer index is still O(n²).
- **Recursion:** write the recurrence. Uneven or subtracting splits: draw the tree.
- **Amortized or expected:** give the worst single operation too. Hash keys a stranger chooses can force the worst case.
- **Space:** the most memory live at once, plus depth, plus hidden copies. A recursion that copies its shrinking half holds O(n) at its peak; one that copies the whole input at each level holds O(n log n). An immutable update costs the size of the structure.
- When the shape of the data changes the answer (balanced or skewed, an early exit), give both.

## Output

```
<scope/fn>:
  time:  O(<derived>)  [worst | amortized | expected]   ← from: <loops / recurrence / argument, path:line>
  space: O(<derived>)                                    ← from: <peak + depth + copies>
  variables: n = <...>, k = <...>
  notes: <gap between cases · hostile input · assumption>
```

A bound with no `← from:` is not an answer. The proof that code really grows this way is an operation count at N and 4N (`complexity-scan`, V590 to V598).
