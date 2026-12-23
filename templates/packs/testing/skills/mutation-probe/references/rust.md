# mutation-probe: Rust

## Rust

- **Tool:** cargo-mutants 27.1.0
- **Diff-scoped run:** `git diff --src-prefix=a/ --dst-prefix=b/ <base>.. > git.diff && cargo mutants --in-diff git.diff`
- **Survivor in the report:** `mutants.out/missed.txt`; `outcomes.json` `summary: "MissedMutant"`; exit 2 = missed
- **Trap:** there is **no `caught` field**; summaries are `Success`, `CaughtMutant`, `MissedMutant`, `Timeout`, `Unviable`, `Failure`

## Run it on the scope

`$W` is the folder the scope script printed, `$BASE` the merge base. Cargo-mutants (exit 2 = missed mutants)

```bash
git diff --src-prefix=a/ --dst-prefix=b/ "$BASE".. > "$W/git.diff" && cargo mutants --in-diff "$W/git.diff"; cat mutants.out/missed.txt
```
