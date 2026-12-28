# mutation-probe: Rust

- cargo-mutants 27.1.0. Survivors: `mutants.out/missed.txt`; exit 2 = missed mutants. In `outcomes.json` the `summary` is `Success`, `CaughtMutant`, `MissedMutant`, `Timeout`, `Unviable` or `Failure`; there is **no `caught` field**.

```bash
git diff --src-prefix=a/ --dst-prefix=b/ "$BASE".. > "$W/git.diff" && cargo mutants --in-diff "$W/git.diff"; cat mutants.out/missed.txt
```
