# mutation-probe: Go

- **gremlins v0.6.0.** A survivor is `LIVED`; `NOT COVERED` → `coverage-gap`. The flag is `--diff` (`--diff-ref`: `unknown flag`). `--threshold-efficacy 80` at 50% still exited 0: gate on `test_efficacy` in the JSON.
- **go-mutesting (avito-tech) v2.3.1.** `go-mutesting ./<changed package>/...`: a **`FAIL`** block with the patch = **survived**, `PASS` = killed. No diff mode. `go install …@v2.3.1` fails (the module path lacks `/v2`): build from the tag.

Gremlins on the scope:

```bash
gremlins unleash --diff "$BASE" --output "$W/g.json" -S lc && jq -r '.files[]|.file_name as $f|.mutations[]|select(.status=="LIVED" or .status=="NOT COVERED")|"\(.status) \($f):\(.line) \(.type)"' "$W/g.json"
```
