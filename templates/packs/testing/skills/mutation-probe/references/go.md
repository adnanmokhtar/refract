# mutation-probe: Go

## Go

- **Tool:** gremlins v0.6.0
- **Diff-scoped run:** `gremlins unleash --diff <base> --output g.json -S lc`
- **Survivor in the report:** `LIVED` (`NOT COVERED` → coverage-gap)
- **Trap:** **the flag is `--diff`** (`--diff-ref`: `unknown flag`); `--threshold-efficacy 80` at 50% efficacy still exited 0; gate on `test_efficacy` in the JSON, not the exit code

## Go

- **Tool:** go-mutesting (avito-tech) v2.3.1
- **Diff-scoped run:** `go-mutesting ./<changed package>/...`
- **Survivor in the report:** a **`FAIL`** block with the patch = **survived**; `PASS` = killed
- **Trap:** no diff mode; `go install …@v2.3.1` fails (module path lacks `/v2`); build from the tag

## Run it on the scope

`$W` is the folder the scope script printed, `$BASE` the merge base. Gremlins

```bash
gremlins unleash --diff "$BASE" --output "$W/g.json" -S lc && jq -r '.files[]|.file_name as $f|.mutations[]|select(.status=="LIVED" or .status=="NOT COVERED")|"\(.status) \($f):\(.line) \(.type)"' "$W/g.json"
```
