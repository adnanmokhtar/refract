# Clone tools per stack

Use the project's own tool and its minimum token count first. Versions checked in October 2026. Run installed tools only: an absent one is `NOT-RUN`, one that errors is `blocked`.

- **Any stack, jscpd 5.4.0:** `jscpd --max-gap-lines 3 --ignore "<globs>" --fail-on-empty -r json -o <dir> .`. On a diff: `--baseline-from-ref <base> --fail-on-new-clones`. Renamed copies: `--ignore-identifiers --ignore-literals`. JS and TS near-misses: `--similarity 0.85`. `--semantic` is experimental and downloads a 548 MB model: never required.
- **Java, Kotlin, C#, Go, Python, Ruby, PHP, Swift, PMD CPD 7.28.0:** `pmd cpd --minimum-tokens 100 --dir src --language java --format xml` (PMD 6's `run.sh` is gone).
- **Go:** `dupl -t 100 ./...`, or golangci-lint `dupl` (150). `if err != nil` is boilerplate: raise the threshold, never report it.
- **Python:** `pylint --disable=all --enable=duplicate-code --min-similarity-lines=6 <pkg>` (R0801). Ruff has no such rule.
- **Ruby:** `flay --mass 32 app lib`.
- **PHP:** jscpd or PMD CPD; phpcpd is archived.
- **No tool:** `scripts/clones.py`, chosen by the script on its own, or with `CLONES=fallback`. Exact copies and gaps of up to 3 lines only. Boilerplate shared by more than 40 places is skipped and counted. `--self-test` checks it.

jscpd's traps, measured on 5.4.0:

1. An empty scan exits 0 with a clean report unless `--fail-on-empty` is set.
2. `-a` makes `--ignore` match the whole path: a checkout under a folder named `fixtures/` or `build/` scans nothing.
3. `--baseline-from-ref` sees the base tree's full paths. Run from the repository root, or every clone reads as new (`neither` equals the total).
4. `--ignore` is one comma-separated list, so `{a,b}` breaks it.
5. Version 4 config keys differ: review an old `.jscpd.json`. In CI the base scan needs the full history (`fetch-depth: 0`).

A fix that rewrote more than 3 lines splits the match: run `--max-gap-lines 10` on those two files.
