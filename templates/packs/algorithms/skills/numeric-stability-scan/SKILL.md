---
name: numeric-stability-scan
description: "Checks statistics, scores, simulations, linear algebra and model code for wrong digits, NaN or infinity, and Bloom filters, HyperLogLog or Count-Min trusted as exact. Not for money kept as float (code-quality correctness-smell-scan)."
kind: skill
pack: algorithms
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: numeric-stability-scan

Each line can be right and the number still wrong. Only for code that computes with floats, and for structures that answer approximately.

## Run it

`RUN=<folder outside the repo> bash <this folder>/scripts/numeric-stability-scan.sh <root> [code-root …]`

Group **G** is the gate: numeric libraries in manifests, files that import one or call a numeric function. With both at 0, §1 to §4 are `N/A (no numeric code: gate 0)`, never `checked`; print the gate line. Groups 5 to 7 run always. `rc=2` on a line: that class is `blocked`. Drop from the gate's list what is not numeric. It cannot see:

- **A calculation written by hand** with no library and no known name. When the product is analytics, scoring or simulation, read those folders anyway and say so.
- **A loop inside a library.** `np.sum` and `np.var` are careful; a manual sum, or `astype(float32)` before a reduction, goes around them. Read what the call does at the locked version.

Reference tools and stable functions per language: `references/lanes.md`. No shell: look for the gate's imports, `+=` in float loops, `exp`, `log`, `prod`, `inv`, `fastmath`, `BF.`, `PF`, `CMS.`.

## When it is a finding

1. **A production path runs it:** a report, a job, a score, a model feature. Not a notebook.
2. **The data reaches the range that loses digits:** cite how many terms and how large, how near the two numbers are, the condition number, or the sketch's real n.
3. **The result needs more than it gets:** a stated tolerance, a reported number, a decision. No tolerance stated: `[report-flagged]`, with the question.
4. **The test fails first:** V608 against `math.fsum`, `Decimal`, `mpmath` or `BigInt` on hard data; V609 for flags and sketches.

**High:** a sketch decides money, a send or a quota; an error changes a saved or billed number. **Medium:** reported statistics, scores, job results. **Low:** display. A few hundred ordinary terms rounded to two places is not a finding.

## The classes

- **§1 A plain running sum (NS-1).** How many terms, how different in size? A float32 total is worse. Safe: a pairwise or compensated library sum, whole-number units, model inference with a stated tolerance. Fix: `math.fsum`, `np.sum`, Kahan, in float64. V608 with (1e16, 1, −1e16) and a million mixed terms.
- **§2 Two near-equal numbers subtracted (NS-2).** Variance as `(Σx² − (Σx)²/n)/n`; `1 − cos x`; `exp(x) − 1`; `log(1 + x)`; the textbook quadratic when `b²` is much larger than `4ac`. Can the data be large with a small spread? Fix: Welford, `np.var`, `statistics.pvariance`; `2·sin²(x/2)`; `expm1`; `log1p`; the stable root, then `c/(a·x1)`. V608 with a mean of 1e9 and a spread of 1.
- **§3 Too large or too small (NS-3).** `exp` passes float64 at about 710; a product of a few hundred small probabilities becomes 0. Fix: subtract the largest before `exp`, `logsumexp`, a sum of logs, `lgamma`. V608 with scores of 1,000 and 400 factors of 1e-3.
- **§4 A solve or loop that cannot be trusted (NS-4).** `inv(X.T @ X) @ X.T @ y` squares the condition number: nearly equal columns, mixed units? A loop until error < ε with no limit on passes, or no relative tolerance? Fix: `lstsq`, QR or SVD with `cond` read; a limit. 4b lists the files that already do it. V608.
- **§5 Flags that break float rules (NS-5).** `-ffast-math`, `-Ofast`, `/fp:fast`, `fastmath=True`: does that build ship, **and** does its code check NaN or infinity, or rely on the order of a sum? V609, both ends cited.
- **§6 A sketch with no stated error (SL-1).** Which n was it made for, which error rate, how many does it really see, and is the error written where the number is read? `new BloomFilter(1000, 4)` says neither; `BF.RESERVE key 0.001 1000000` says both. V609: fill to n, measure.
- **§7 A sketch treated as exact (SL-2).** What does a "yes" decide: a skipped charge, a skipped message, a blocked user, a bill? Safe: each "yes" checked at the source, a fast "no", a count shown as approximate. V609: watch for the exact check on the "yes" path.

```
BAD:   if (await seen.has(renewalId)) return; await chargeRenewal(renewalId)
GOOD:  if (await seen.has(renewalId) && await renewals.exists(renewalId)) return; …
```

## Owners

Money as float: code-quality `correctness-smell-scan` §4, a money column database `schema-integrity-scan` §4, rounding rules business `pricing-rule-scan`. Float `==`, NaN compares: code-quality §2. Overflow of whole numbers, division: §4. An exact set that grows forever: performance `memory-growth-scan` §1. List them, tagged `(owner pack <x> not installed)` when so; do not grade.

Many hits: one group per calculation; saved, billed or reported numbers first; the rest is `Live, unreviewed (k groups / n hits)`.

## Output

The gate line, then one line per finding, standing alone, opening with its full path:

```
stats/reading_speed.py:18  §2 NS-2 medium  var = (sq - s*s/n)/n over values near 4e8 with a spread near 2e3; the report flags change above 0.5 %; nightly job. V608: relative error 3e-2. Fix: statistics.pvariance. [report-with-fix]
```

`[report-with-fix]`: range and tolerance cited, the test failed first. `[report-flagged]`: one link unproven, named, with the test that settles it. Then all seven classes: `checked (k → m)`, `N/A (reason)`, `blocked (reason)` or `Live, unreviewed (…)`.

## Stops

- Never fix with "use double", "use Decimal everywhere" or a wider tolerance: name the stable method.
- Refute with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/algorithms.md` (§ 36–40). Alone: a second pass, tagged `self-verified`.
