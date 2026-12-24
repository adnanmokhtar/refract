# Graph, boundary and complexity tools per stack

The project's own tool first. Versions checked in October 2026. Run installed tools only.

- **TypeScript, JavaScript.** Graph and cycles: dependency-cruiser 18.5.0 (`--metrics` gives Ca, Ce, I; `moreUnstable` is the stable-to-unstable rule), madge `--circular`, knip `--include cycles`. Boundaries: dependency-cruiser `forbidden` (`--baseline-mode shrink-only`), eslint-plugin-boundaries `boundaries/dependencies`, `no-restricted-imports`, import-x `no-restricted-paths`, `@nx/enforce-module-boundaries`, Sheriff. Complexity: ESLint `complexity`, lizard.
- **Python.** Graph: the Refract graph, `pydeps --show-cycles`. Boundaries: import-linter `lint-imports` (`layers`, `forbidden`, `independence`); Tach. Complexity: Ruff `C901`.
- **Go.** Graph: `go list`; package cycles do not compile, so §2 is N/A. Boundaries: go-arch-lint, depguard, `internal/`. Complexity: `gocyclo -over`, `gocognit -over`.
- **Java, Kotlin.** Graph: ArchUnit `slices().should().beFreeOfCycles()`, jdeps. Boundaries: ArchUnit `layeredArchitecture()`, `FreezingArchRule`, Konsist. Complexity: PMD, detekt.
- **.NET.** ArchUnitNET for both. Complexity: CA1502, CA1506.
- **Ruby:** packwerk `bin/packwerk check`; RuboCop `Metrics/*`. **PHP:** `deptrac analyse`; PHPMD. **Rust:** `cargo modules dependencies --lib --acyclic`, crate split; clippy.
- **Any stack, complexity:** lizard 1.24.0 `--csv`.

Traps, all measured:

1. dependency-cruiser 18.5.0 refuses Node 23 (`^22||^24||>=26`). The script prints §2 `blocked` for that root and lists the Refract graph's cycles as candidates.
2. `--ts-config apps/x/tsconfig.json` from the repository root cannot read its `extends`: run from that folder. The script does.
3. `dependencyTypesNot: ['type-only']` on `to` alone still counts cycles closed by a type import: `viaOnly` needs the same filter.
4. One module imported as a value and re-exported as a type gives two edges: it is type-only only when every edge is. A home-made cycle gate that got this wrong missed a 12-file cycle. When a project gate and the tool disagree, the gate's blind spot is the finding.
5. The Refract graph (`~/.claude/scripts/build-graph.py --corpus=project`) reads tsconfig paths and workspace exports, and marks each edge value, type or dynamic. It cannot read aliases declared in JavaScript, so for TypeScript it is the fallback.
6. A checkout you must not write: `RO=1`. The graph cache is off (`--no-cache`) and dependency-cruiser runs from the scratch folder.

History younger than 90 days, shallow or squashed makes §9 `blocked`, not calm. Fixes filed as `chore:` hide the fix share: read the top files' commit subjects.
