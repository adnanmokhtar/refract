---
name: numerical-methods
kind: ai-pattern
pack: algorithms
---

# Pattern: Numerical methods (precision, stability, conditioning)

> **Hard rule.** Numeric code says which tolerance it needs and uses the stable form. A plain sum of many floats, a sum-of-squares variance, or a solve through an inverse is a wrong number, not a style choice.

## Gate: only numeric code

For a project with a numeric library in a manifest (numpy, scipy, pandas, polars, statsmodels, scikit-learn, torch, jax, numba, mpmath, mathjs, simple-statistics, ml-matrix, tfjs, gonum, Commons Math, ndarray, nalgebra, statrs, Math.NET) or code that calls a numeric function (`np.linalg`, `np.var`, `pvariance`, `logsumexp`, `softmax(`, `lstsq`). `numeric-stability-scan` group G prints both counts. At 0 this page does not apply. Money never belongs here (§ Routed).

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

**Tolerance.** An absolute one (`abs(a-b) <= eps`) works near 0 and fails for large values; a relative one scales. Use both: `math.isclose(a, b, rel_tol=, abs_tol=)`, `numpy.isclose`. `Number.EPSILON` is relative to 1.

**Condition number.** At `1e12`, float64's 16 digits leave about 4 good ones, and no method brings them back. Read `cond(A)` before trusting a solve; never build an inverse to multiply by it.

**Libraries:** which function in which language is in `numeric-stability-scan` `references/lanes.md`.

## Detectors

`numeric-stability-scan`: §1 sums · §2 near-equal subtraction · §3 overflow and logs · §4 solves and iteration (V608) · §5 flags (V609).

## Routed

Float `==`, NaN compares, division, whole-number overflow: code-quality `correctness-smell-scan` §2 and §4. Money as float: code-quality §4, a money column database `schema-integrity-scan` §4, rounding rules business `pricing-rule-scan`. Without the pack: listed as `<class> (owner pack <x> not installed)`. Decimals are for money, not for simulation.

## Closure verbs

`report-with-fix`: the line and the stable form. `report-flagged`: the tolerance is a decision for its owner. `dismiss`: precedents § 36 to § 38 (a pairwise library sum, whole-number units, inference with a stated tolerance). `route-code-quality`: money or float `==`.
