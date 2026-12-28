# Proof oracles: code quality, types, logic, copies and metrics

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Feed one concrete input to the real entry point and show the wrong outcome. A maintainability claim runs one command on the merge-base and on the head and prints both numbers. Probe on a scratch branch; prove the restore with `git diff --exit-code`. Settled questions: [`../precedents/code-quality.md`](../precedents/code-quality.md).

## Oracles

- **Boundary value vector** (V80, V81, V83): a malformed, null or wrong-typed value at the boundary crashes deep inside or writes a wrong value before the fix, and is refused with a typed error at the boundary after
- **Metric ratchet** (V82, V86): the same command on base and head: the number on changed code does not grow, the targeted number falls, and no suppression, ignore path or threshold was loosened to get there

## Boundary value vector

Feed the boundary the null family (absent key, `null`, `undefined`, `""`, `0`, `false`, `NaN`, an empty array), a wrong type (`"12"`
for `12`), a missing required field, an extra field, an unknown enum string, truncated JSON and a non-JSON body. For a non-null
assertion, make its source miss. Before the fix: a `TypeError` deep in the call, `undefined` rendered, a wrong row written. After: a
typed 400 / 422 or parse error at the boundary. Property tests generate the rest; record the seed in the finding.

## Checker diagnostic

Turn the strictness on in a scratch config, run, keep the lines in the cited files, delete the scratch config:

```bash
printf '{"extends":"./tsconfig.json","compilerOptions":{"strict":true,"noEmit":true}}\n' > tsconfig.cq-probe.json
npx tsc -p tsconfig.cq-probe.json | rg -n 'src/orders/'; rm tsconfig.cq-probe.json; git status --porcelain
mypy --strict app/orders/                       # or a scratch [tool.mypy] override removing ignore_errors for the module
dotnet build -p:Nullable=enable -p:WarningsAsErrors=nullable
vendor/bin/phpstan analyse -l max src/Orders
```

Remove a per-file opt-out (`@ts-nocheck`, `# mypy: ignore-errors`, `#nullable disable`, `# typed: false`) in a scratch copy instead.
The number of diagnostics in the blind zone is the finding's size; each one at a reachable line is a correctness candidate of its own.

## Unsuppressed re-run

`npx eslint --no-inline-config <file>`; `ruff check --ignore-noqa <file>`; `mypy --warn-unused-ignores`; for `@ts-ignore`,
`@ts-expect-error`, `//nolint`, `@SuppressWarnings` or `#[allow]`, delete the directive in a scratch copy and run the compiler or
linter. A diagnostic at the line is live and hidden; none is a stale suppression (a maintainability item).

## Divergence

Feed both implementations the same generated inputs (fast-check `{ seed: 42, numRuns: 1000 }`; Hypothesis
`@settings(derandomize=True)`). The first differing input is the witness; `git log -S '<the fixed token>' --oneline -- <both paths>`
shows which copy got the last fix.

## Metric ratchet

Check the merge-base out in a scratch worktree, run one counting command over the changed files in both trees, and compare per file:
an escape-hatch regex, `npx type-coverage --at-least <base %> --strict --detail`, `lizard -C 10 -w <files>`,
`npx depcruise src --output-type json`, `jscpd --baseline-from-ref "$BASE" --fail-on-new-clones src` (installed tools only).

Then prove nothing was gamed: `git diff "$BASE"...HEAD -U0 | rg '^\+' | rg -n '<suppression or escape regex>'` prints nothing, and the
diff of the lint, compiler and analyser configs loosens no threshold, adds no ignore path and turns off no strict flag. Baseline files
(`eslint-suppressions.json`, `phpstan-baseline.neon`, `.dependency-cruiser-known-violations.json`) may only shrink.

## The fix loop (code quality)

**Correctness lane, per finding:** re-verify; reproduce failing-first at the real entry point with the reported input; fix at the root
with the project's own primitive (the error mapper, the shared HTTP client, the validator, the clock); run the class's variants (the
ones that already pass are the controls); re-run the detector that raised it on the patched line; sweep siblings with the ledger
`N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../fix-bug-core.md)); run the suite. These fixes **change
behaviour** on purpose: a characterization test that pins the old behaviour is the wrong harness for them.

**Maintainability lane, per finding:** commit characterization tests on the base first; refactor with an engine where one exists, one
refactoring kind per commit; then the metric ratchet, a clean suite run, zero snapshot updates in the refactor commit, and a one-line
canary break that turns the pin red.

**Never a fix:** widening a catch, adding a suppression or `as any`, special-casing the reported input, deleting the test that failed,
or loosening a threshold. **Stop and ask** before changing a public API or wire contract, a stored data format, a rounding mode or
business timezone, or deleting code with no in-repo caller that may be public API.

## Evidence block (code quality)

```text
claim:     <correctness | maintainability>: the sentence from precedents/code-quality.md
oracle:    <name>: <exact command>; before: <wrong output | crash | count>; after: <expected | count>
input:     <the concrete value, the failure injected, the environment>          (correctness)
base/head: <metric> <base> → <head> on <files>, by <tool@version>               (maintainability)
variants:  <V-number>: <k of n> pass after the fix; controls unchanged
redetect:  <detector §n> at <file:line> quiet after the fix
verdict:   proven (oracle) | Unconfirmed (settling test: <path or command>) | Refuted (gate <n>: <reason>)
```

## Class variants

### V80. Unchecked cast at a boundary: boundary value vector

- a parsed body, response, queue payload, env var or storage value under `as T`; Python `cast(T, json.loads(…))`, `Model(**payload)` with no validation; Go `x.(T)` without `, ok`; Kotlin `as`, Swift `as!`, Rust `.unwrap()` on parsed input; a cast of a deserializer's result
- pass: a typed refusal at the boundary for every vector above; valid input unchanged

### V81. Non-null assertion on a nullable: boundary value vector

- postfix `!`, Kotlin `!!`, Rust `.unwrap()` on a lookup, Python `assert x is not None` (gone under `-O`)
- the source misses: a map lookup, a `find`, an optional relation or column, an unset config key, an empty array's first element, a DOM query
- pass: the miss takes a defined path (typed error, 404, default per spec), never a crash or `"undefined"` in output

### V82. Checker off or untyped surface: checker diagnostic, metric ratchet

- **Proof**: the checker, with the strictness turned on in a scratch config, prints a diagnostic at the cited line; quiet after the fix. A static fact
- a strict flag set false; a per-file opt-out; a module-wide ignore; a low analysis level; an untyped or raw type on an exported signature; a double cast (`as unknown as`)
- pass: the scratch strict run is quiet on the cited files, and on a diff the escape count on changed files does not grow

### V83. Logic, equality, number and time traps: boundary value vector, TZ perturbation

- an ignored pure result (`str.replace`, `concat`, immutable date math); `==` coercion, NaN, `is` on literals, `equals` without `hashCode`; a mutable default argument; a closure over a loop variable on Go < 1.22; numeric `.sort()` with no comparator; float money; a non-exhaustive switch on a domain enum (add a member); naive time
- time: the suite under `TZ=Pacific/Kiritimati`, `TZ=Etc/GMT+12` and `TZ=Asia/Kathmandu`, the US and EU DST gap and overlap days of the current year, 29 February, month-end + 1 month
- pass: every partition gives the specified result

### V84. Suppression hiding a live diagnostic: unsuppressed re-run

- **Proof**: the rule re-run with its suppressions ignored prints a live diagnostic at the suppressed line
- line-scoped, file-wide and blanket suppressions
- pass: the code no longer triggers the rule with the suppression removed; a stale suppression is deleted

### V85. Divergent copy of one rule: divergence

- **Proof**: two implementations of one rule, fed the same generated inputs with a fixed seed, disagree; the first differing input is the witness
- every copy of the rule (API and worker, client and server, two services), ≥ 1,000 generated inputs, plus the input the one-sided fix was for
- pass: all copies agree, or one implementation remains

### V86. Maintainability regression: metric ratchet, boot

- **Proof**: the application starts, or every entry module imports, after a cycle is cut or dead code is removed (`smoke-verify`)
- complexity, length, coupling, cycles, dead code, duplication and type escapes, each measured on the changed files at base and head
- pass: the targeted number falls, no other number on changed code grows, baselines only shrink, and the app boots
