# Languages: libraries, references, stable functions

Open to pick the reference for V608, or the function a fix should name.

| Language | Libraries (the gate) | Reference for V608 | Fix with |
|---|---|---|---|
| Python | numpy, scipy, pandas, polars, statsmodels, scikit-learn, torch, jax, numba, mpmath, `statistics` | `math.fsum`, `fractions.Fraction`, `decimal` with more digits, `mpmath` | `math.fsum`, `np.sum` (pairwise), `statistics.fmean`, `pvariance`, `np.var`, `np.expm1`, `np.log1p`, `scipy.special.logsumexp`, `np.linalg.lstsq`, `solve`, QR, SVD, `cond` |
| TS, JS | mathjs, simple-statistics, ml-matrix, @tensorflow/tfjs, ndarray | scaled `BigInt`, a Kahan sum | a compensated or pairwise sum, Welford, `Math.expm1`, `Math.log1p`, a max-shifted softmax |
| Go | gonum | `math/big.Float` | `gonum/floats.Sum` (read its method), `gonum/stat`, `gonum/mat` |
| JVM | Apache Commons Math | `BigDecimal` with a `MathContext` | Commons Math `Variance` (read the version's method), `QRDecomposition` |
| .NET | Math.NET Numerics | `decimal`, as reference only | Math.NET `Statistics`, `QR()`, `Svd()` |
| Rust | ndarray, nalgebra, statrs | `rug`, a compensated sum | a compensated sum, `nalgebra` QR or SVD |
| C, C++, Fortran | BLAS, LAPACK | long double, MPFR | LAPACK solvers, no explicit inverse, no fast-math over NaN checks |
| Sketches | RedisBloom (`BF`, `CF`, `CMS`, `TDIGEST`), Redis `PF*`, `bloom-filters`, `pybloom*`, `pyprobables` | a seeded fill at the stated n | `BF.RESERVE key p n`, HLL precision stated, `CMS.INITBYPROB ε δ`, the exact check behind a "yes" |

CWE: §1, §2, §5, §6 1339 · §3 190 and 1339 · §4 1339 and 835 · §7 697.
