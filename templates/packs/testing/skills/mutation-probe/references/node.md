# mutation-probe: JavaScript and TypeScript

## JS / TS

- **Tool:** StrykerJS `@stryker-mutator/core` 10.0.0 (Node ≥ 22) + a runner plugin
- **Diff-scoped run:** `npx --no stryker run --mutate "<file:start-end,…>" --reporters clear-text,json` (`--checkers typescript` with the TS checker)
- **Survivor in the report:** `reports/mutation/mutation.json` → `status: "Survived"`
- **Trap:** **No `--since`**; `stryker run --since` exits `error: unknown option '--since'`; `--incremental` diffs against its own last report (`reports/stryker-incremental.json`), not git. Never a bare `npx stryker` without the local install: it fetches the abandoned `stryker` 0.x package (`npx --no` refuses instead)

## Run it on the scope

`$W` is the folder the scope script printed, `$BASE` the merge base. StrykerJS; hunk ranges as --mutate (a range entry cannot be mixed with a glob in the same entry)

```bash
npx --no stryker --version >/dev/null 2>&1 || echo "NOT-RUN (StrykerJS not installed; to enable: npm i -D @stryker-mutator/core @stryker-mutator/vitest-runner)"
npx --no stryker run --mutate "$(awk -F: '$1 ~ /\.(c|m)?[jt]sx?$/' "$W/ranges" | paste -sd, -)" --reporters clear-text,json
jq -r '.files|to_entries[]|.key as $f|.value.mutants[]|select(.status=="Survived" or .status=="NoCoverage")|"\(.status) \($f):\(.location.start.line) \(.mutatorName) -> \(.replacement)"' reports/mutation/mutation.json
```
