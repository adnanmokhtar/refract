# Languages: analyzer rules and fixes

Open for the exact rule name in a language, or the primitive a fix should name. Run an analyzer only when its binary is already in the project, at the locked version; otherwise `NOT-RUN (<reason>)`, never a pass, never installed. No linter flags a list searched inside a loop.

| Language | Rules that match a class exactly | Read by | Fix with |
|---|---|---|---|
| TS, JS | Biome `lint/performance/noAccumulatingSpread` (reduce only; misses `acc.concat` and loops), oxlint `oxc/no-accumulating-spread` (reduce and loops). unicorn `prefer-set-has` is style, not a finding | `algo-sites.py`, with `.vue` and `.svelte` scripts; 1h, 2a | `Set`, `Map`, `push`, a head index, `Map.groupBy` |
| Python | Ruff `RUF017` (`sum(lists, [])`). `PERF*` rules are constant factors | `algo-sites.py`; 2b | `set`, `dict`, `extend`, `deque`, `itertools.chain` |
| Go | staticcheck `SA6000` (a regex match in a loop; false on a switch in a map range) | 1a, 2c, 3, 4, 5, 9a, 10 | `map[K]struct{}`, `strings.Builder`, a ring buffer, compile once |
| Java, Kotlin | SpotBugs `SBSC_USE_STRINGBUFFER_CONCATENATION`, `IIL_PATTERN_COMPILE_IN_LOOP[_INDIRECT]`; PMD `UseStringBufferForStringAppends` (`AvoidInstantiatingObjectsInLoops` is noise); CodeQL `java/unreachable-exit-in-loop`, `java/constant-loop-condition` | 1b, 2c, 2e, 3, 4, 5, 9b, 10 | `HashSet`, `HashMap`, `StringBuilder`, `ArrayDeque`, a static `Pattern` |
| .NET | none (`DOTNET_CLI_TELEMETRY_OPTOUT=1`) | 1c, 2c, 3, 4, 5, 9b, 10 | `HashSet<T>`, `StringBuilder`, `Queue<T>`, `ToDictionary` once |
| Ruby | RuboCop Performance `CollectionLiteralInLoop`, `ConstantRegexp` | 1d, 1e, 2d, 3, 9c, 10 | `Set`, `<<`, `index_by` once |
| PHP | none | 1f, 3, 5, 9c, 10 | `isset($map[$k])` after one `array_flip`, `SplQueue` |
| Rust | Clippy `regex_creation_in_loops`, `manual_contains` (group not verified) | 1g, 4, 5, 10 | `HashSet`, `VecDeque`, a `LazyLock` regex |
| SQL | none | 7a, 7b, 7c, 8 | `CYCLE … SET` (PostgreSQL 14 and later), a path array, a depth column, a unique key with strict `>` |

No search sees a regex compiled per iteration in Python; read for it. A regex compiled once and only used in a loop is fine.

CWE: §1 407 and 1067 · §2 407 and 1046 · §3 407 · §4 1176 · §5 407 · §6 407 and 770 · §7 674 · §8 835 and 674 · §9 407 · §10 835.
