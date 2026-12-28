# mutation-probe: JavaScript and TypeScript

- StrykerJS `@stryker-mutator/core` 10.0.0 (Node ≥ 22) with a runner plugin; `--checkers typescript` when the TS checker is installed. A survivor is `status: "Survived"` in `reports/mutation/mutation.json`.
- **No `--since`** (`error: unknown option`). `--incremental` compares with its own last report, not with git.
- Never a bare `npx stryker` without the local install: it fetches the abandoned `stryker` 0.x package; `npx --no` refuses instead.
- In `--mutate`, a range entry cannot be mixed with a glob in the same entry.

```bash
npx --no stryker --version >/dev/null 2>&1 || echo "NOT-RUN (StrykerJS not installed; to enable: npm i -D @stryker-mutator/core @stryker-mutator/vitest-runner)"
npx --no stryker run --mutate "$(awk -F: '$1 ~ /\.(c|m)?[jt]sx?$/' "$W/ranges" | paste -sd, -)" --reporters clear-text,json
jq -r '.files|to_entries[]|.key as $f|.value.mutants[]|select(.status=="Survived" or .status=="NoCoverage")|"\(.status) \($f):\(.location.start.line) \(.mutatorName) -> \(.replacement)"' reports/mutation/mutation.json
```
