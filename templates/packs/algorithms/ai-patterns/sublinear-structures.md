---
name: sublinear-structures
kind: ai-pattern
pack: algorithms
---

# Pattern: Sub-linear / probabilistic structures

> **Hard rule.** An approximate structure is a deliberate choice: name the memory limit the exact one breaks, state the size and the error it was made for, and never let its answer alone decide money, access or a send.

## When to use

- The exact set or counter does not fit in memory, or the data is a stream seen once, **and** a small known error is acceptable.
- Not when the answer must be exact (billing, login, removing duplicates that matter), when `n` is small (10,000 items: a `Set`), or when its kind of error is the harmful one.

## The structures

| Structure | Answers | Memory | Its error |
|---|---|---|---|
| **Bloom filter** | have I seen x? | a few bits an item | false "yes", never a false "no"; no delete (cuckoo or counting filter for that) |
| **HyperLogLog** | how many different values? | 1.5 to 16 KB for billions | about 0.8 to 2 %; shards can be merged |
| **Count-Min** | how often did x occur? | a fixed grid | counts too high, never too low |
| **Reservoir sample** | k fair samples from a stream of unknown length | k items | none: a true uniform sample |

Quantiles over a stream: t-digest or GK. Similarity of sets: MinHash.

## Sizing

- **Bloom:** for `n` items at false-yes rate `p`, bits `m = −n·ln(p)/(ln 2)²`, hashes `k = (m/n)·ln 2`. One million at 1 %: about 1.2 MB, 7 hashes. `BF.RESERVE key p n`.
- **HyperLogLog:** `2^b` registers give an error near `1.04/√(2^b)`; `b = 14` is about 0.8 %.
- **Count-Min:** width `⌈e/ε⌉`, depth `⌈ln(1/δ)⌉`: too high by at most `ε·N`, with probability `1 − δ`. `CMS.INITBYPROB key ε δ`.

Write the size and the error where the number is **read**, not only where it is made. Past its `n`, a filter's false-yes rate climbs: plan when it is rebuilt.

## Detectors

`numeric-stability-scan`: §6 no stated size or error (SL-1) · §7 the answer alone decides something exact (SL-2). Proof V609. The fix for §7: use it as a fast "no", check every "yes" at the source, and count anything billed exactly.

## Routed

An exact set or map that grows without end: performance `memory-growth-scan` §1; a sketch is one of its fixes, chosen here. An index or a stored count may be the better answer: database. A sketch where a `Set` fits: raise it in review, not as a finding.

## Closure verbs

`report-with-fix`: the line, the structure and its sizing, or the exact check behind it. `report-flagged`: whether an approximate answer is acceptable is its owner's decision. `dismiss`: precedents § 39 (used only as a fast "no") and § 40 (shown as approximate).
