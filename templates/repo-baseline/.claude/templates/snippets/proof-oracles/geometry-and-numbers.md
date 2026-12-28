# Proof oracles: algorithms, geometry and numbers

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
  covers the scanner. Re-check a fix with the same command: the row is gone, or its hint became `set`,
  `const-small` or `below-budget` with the new cap cited.
- **Geodesy** (V605–V607): the reference is geographiclib or turf, or haversine on the WGS-84 mean
  radius 6,371,008.8 m, stated in the test; PostGIS vectors in a scratch container with the project's
  migrations (started only on the user's word, and the report says it was removed).
- **Numeric** (V608): `math.fsum`, `fractions.Fraction`, `decimal` with a raised context precision,
  `mpmath` when installed, `BigInt` scaled integers in JS; `numpy.linalg.cond` before a solve.
- **Flags and sketches** (V609): search every build file the release uses (CMake, `setup.py`,
  `pyproject.toml`, `.csproj`, `numba.jit` decorators) for the flag; fill a sketch with its stated n
  distinct seeded keys and query n non-members to measure the false-positive rate.

## Class variants

### V605. Geodesic vectors (`algorithm-contract-scan` §8)

- **Proof**: 1° of longitude at the equator (≈ 111.3 km), 1° of longitude at 60° N (≈ half of it) and a long-haul pair, each within the design tolerance (0.5 % by default) of the reference; a SQL distance returned in metres
- Euclid on latitude and longitude; degrees passed to `sin` / `cos`; mixed earth-radius units (6371 km, 6378137 m, 3958.8 mi); PostGIS `ST_Distance` / `ST_DWithin` / `ST_Buffer` on `geometry(…, 4326)` (degrees); a bounding box used as a radius
- pass: as the proof; `::geography`, `ST_DistanceSphere` or a projected metric SRID are the controls (§ 25)

### V606. Axis round trip (`algorithm-contract-scan` §9)

- **Proof**: the asymmetric point (−33.87, 151.21) crosses every boundary (API, DB, GeoJSON, map) unchanged; a swapped latitude fails `|lat| ≤ 90` at the boundary
- `ST_MakePoint(lat, lng)` / `ST_Point(lat, …)`; GeoJSON `coordinates: [lat, lng]`; Mongo `2dsphere` points; Mapbox calls fed `[lat, lng]`; a mapper between a lat-first API (Google, Leaflet) and a lon-first store
- pass: as the proof; a Leaflet `[lat, lng]` call is the control (§ 24)

### V607. Wrap-around (`algorithm-contract-scan` §10)

- **Proof**: a radius or bbox search centred at lon 179.9 finds a point at −179.9; a polar bbox; bearings normalised to [0, 360) and longitudes to [−180, 180)
- `lng BETWEEN min AND max` with east < west; longitude arithmetic without normalisation
- pass: the ±180 search finds both sides; the box is split at the antimeridian; a service area that cannot cross ±180° is the control (§ 35)

### V608. High-precision reference (`numeric-stability-scan` §1–§4)

- **Proof**: on adversarial data (1e16, 1, −1e16; a mean of 1e9 with a spread of 1; probabilities of 1e-300; a Hilbert matrix) the result is within the stated relative tolerance of the reference; `cond` is computed before a solve is trusted; an iterative method stops at its max-iteration bound
- naive `+=` over many or mixed-magnitude floats, float32 accumulators; Σx² − (Σx)²/n variance, `1 − cos x`, the textbook quadratic, `exp(x) − 1`, `log(1 + x)`; products of probabilities, softmax without the max shift, factorial ratios; an explicit inverse, normal equations, an iterative method with only an absolute tolerance
- pass: as the proof; `math.fsum`, pairwise `np.sum`, Welford, `expm1` / `log1p`, `logsumexp`, `lstsq` / QR / SVD are the fixes; `np.sum` and `statistics` are the controls (§ 36)

### V609. Flag and sketch error (`numeric-stability-scan` §5, §6, §7)

- `-ffast-math`, `-Ofast`, `-funsafe-math-optimizations`, `numba.jit(fastmath=True)`, `/fp:fast`, `<FloatingPointModel>Fast`; a Bloom filter, HyperLogLog, Count-Min or t-digest with no stated n / p / precision / ε / δ; one that decides a charge, a send, a quota or a bill
- pass: no flag on a build that ships numeric code; the measured error at the stated n is within the stated bound; every positive that decides money, a send or a quota is confirmed against the source of truth (a negative pre-filter is the control, § 39)
