---
name: numerical-methods
kind: ai-pattern
pack: algorithms
---

# Pattern: Numerical methods (precision, stability, conditioning)

> **Hard rule.** Numeric code says which tolerance it needs and uses the stable form. A plain sum of many floats, a sum-of-squares variance, or a solve through an inverse is a wrong number, not a style choice.

For a project with a numeric library, or code that calls a numeric function (`numeric-stability-scan` group G counts both; at 0 this page does not apply). Never for money: decimals are for money, not for simulation.

## The regimes

Each float64 step rounds by about `2.2e-16` of the value, float32 by about `1.2e-07`. The errors add up, and an ill-conditioned problem multiplies them.

| Concern | Wrong | Right |
|---|---|---|
| **Sum** | `for x: total += x` over many terms | `math.fsum`, `np.sum` (pairwise), Kahan; add in float64 |
| **Variance** | `(Σx² − (Σx)²/n)/n` | Welford, `np.var`, `statistics.pvariance` |
| **Small arguments** | `exp(x) − 1`, `log(1 + x)`, `1 − cos x` | `expm1`, `log1p`, `2·sin²(x/2)` |
| **Quadratic roots** | `(−b ± sqrt(b² − 4ac)) / 2a` | the root with no subtraction, then `x2 = c/(a·x1)` |
| **Overflow, underflow** | `exp` of a large score, a product of probabilities | logs, `logsumexp`, subtract the largest first |
| **Linear solve** | `inv(XᵀX) @ Xᵀy` | `lstsq`, QR, SVD, with `cond` read |
| **Iteration** | `while err > tol` | a limit on passes, a relative and an absolute tolerance |
| **Build flags** | `-ffast-math`, `-Ofast`, `fastmath=True`, `/fp:fast` | none on code that checks NaN or relies on sum order |

**Tolerance.** Absolute works near 0 and fails for large values; relative scales. Use both: `math.isclose(a, b, rel_tol=, abs_tol=)`. `Number.EPSILON` is relative to 1.

**Condition number.** At `1e12`, float64's 16 digits leave about 4 good ones, and no method brings them back.

Which function in which language: `numeric-stability-scan` `references/lanes.md`. Its §1 to §5 find these faults; its § Owners says whose float `==`, overflow and money are.
