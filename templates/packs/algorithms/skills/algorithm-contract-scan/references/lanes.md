# Languages: analyzer rules, stable sorts, primitives

Open for the exact rule, to know whether a sort is stable, or for the primitive a fix should name. Run an analyzer only when its binary is already in the project, at the locked version; otherwise `NOT-RUN (<reason>)`, never a pass, never installed. Semgrep only with the team's own local rules and `--metrics=off`.

| Language | Rules that match a class | Stable sort? | Fix with |
|---|---|---|---|
| TS, JS | none | yes (ES2019 and later) | `crypto.randomInt`, lodash `shuffle`, `Map.groupBy`, turf, geographiclib |
| Python | none (`S311` is security's) | yes | `bisect` on a list sorted by the same key, `random.shuffle`, `secrets`, `hashlib`, geographiclib, pyproj |
| Go | staticcheck `SA4030` (a `rand` call that always gives 0) | `sort.Slice`, `slices.SortFunc` no; `sort.SliceStable`, `slices.SortStableFunc` yes | `rand.Shuffle`, `rand.Perm`, `hash/fnv` unsigned |
| JVM | SpotBugs `RV_REM_OF_HASHCODE`, `RV_REM_OF_RANDOM_INT`, `RV_ABSOLUTE_VALUE_OF_HASHCODE`, `RV_ABSOLUTE_VALUE_OF_RANDOM_INT`, `DM_NEXTINT_VIA_NEXTDOUBLE`, `DMI_RANDOM_USED_ONLY_ONCE` (style codes need a raised threshold); Error Prone `RandomCast`, `RandomModInteger`, `MathAbsoluteNegative` | objects yes | `Collections.shuffle`, `Math.floorMod`, `ThreadLocalRandom.nextInt(a, b)`, a comparator that agrees with `equals` |
| .NET | none (`DOTNET_CLI_TELEMETRY_OPTOUT=1`) | `List.Sort`, `Array.Sort` no; `OrderBy().ThenBy()` yes | `Random.Shared.Next(a, b)`, `RandomNumberGenerator.GetInt32` |
| Ruby | none | not verified: add the index as a tie-break where ties show | `shuffle`, `sample`, `index_by` with a uniqueness check |
| PHP | none | `usort` from PHP 8.0 (read the `php` constraint) | `random_int`, `shuffle` |
| Rust | none | `sort_unstable*` no; `sort_by` yes; from 1.81 an order that is not total may panic | `rand::seq::SliceRandom::shuffle` |
| C++ | none | `std::sort` no; `std::stable_sort` yes | `std::shuffle` with one engine |
| SQL, PostGIS | none | database's question | `::geography`, `ST_DistanceSphere`, a metric SRID, `ST_MakePoint(lon, lat)` |

CWE: §1 697 and 193 · §2 697 · §3 697 · §4 193 and 835 · §5 330 · §6 330 · §7 330 and 190 · §8 to §10 682.
