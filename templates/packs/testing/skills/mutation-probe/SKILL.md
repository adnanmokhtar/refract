---
name: mutation-probe
description: "Use to measure whether tests would catch a break in given lines, after a fix or before a risky refactor. Runs the repo's mutation tool on changed or named lines (or seeds one mutant by hand), reports the mutants that survive, and writes the evidence row a fix needs."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mutation-probe

Break one line on purpose (`>` to `>=`, `return total` to `return 0`) and run the tests that reach it. If they stay green, that break would ship. This is a tool you
run on lines someone names, never on a whole repo in CI. Lines no test runs belong to `coverage-gap`.

## Pre-flight

`bash <this skill's base directory>/scripts/mutation-probe.sh <root>` (installed as `.claude/skills/mutation-probe/scripts/`) prints the mutation tools the repo has (group 0), the
changed lines and hunks (1) and what is left without blank lines, imports and logging (2). `SCOPE="<paths>"` takes whole files; otherwise it is the diff
against `BASE_REF` (default `origin/main`). Its last line names three files; their folder is `$W` in the commands below.
`blocked (no merge-base)`: set one of the two. Never widen it to the whole repo.

**No Bash:** nothing here can be measured. Read the assertion instead (`assertion-strength-scan`) and print `blocked (no shell)`.

## Adapt to the codebase

Use the tool the repo has; never add one unasked. Open its page for the exact command, how a survivor reads in its report, and its trap:
[`node`](references/node.md), [`python`](references/python.md), [`jvm`](references/jvm.md), [`go`](references/go.md), [`rust`](references/rust.md), [`php`](references/php.md),
[`ruby`](references/ruby.md), [`dotnet`](references/dotnet.md), [`c-cpp`](references/c-cpp.md).

These flags do not exist or were removed: StrykerJS `--since`, mutmut `--paths-to-mutate`, PIT `scmMutationCoverage`, gremlins `--diff-ref`. In go-mutesting `FAIL` means survived.
Read the report, not the exit code: gremlins can exit 0 below its threshold. `mutant` (Ruby) needs a paid licence for private code: `blocked (licence)`.

## By hand: no tool, or one line

One operator per branch, one line at a time. The file must be clean; else use `git worktree add "$W/seed" HEAD`, with the packages installed or linked there.

```bash
f=src/pricing.ts; L=42; T='npx --no vitest run src/pricing.spec.ts'      # T = the tests that run line L
git diff --quiet -- "$f" || echo "uncommitted edits in $f: seed in a scratch worktree instead"
cp "$f" "$W/seed.orig"; sed -i.bak "${L}s/ > / >= /" "$f" && rm -f "$f.bak"
git diff --numstat -- "$f"                                          # must read `1 1 <f>`
eval "$T"; echo "exit=$? (0 = SURVIVED; 127 = the tests never ran)"
cp "$W/seed.orig" "$f"; git diff --exit-code -- "$f" && echo restored
```

Operators: `>` and `>=`; a condition negated, or forced true or false; `&&` and `||`; one more, one less; **a wrong value of the right type** (never a `throw`, which fails any test);
a statement removed. Label it `manual-seed`.

## What counts

A survivor is a finding when a test ran the line, the line is not logging, metrics or wiring (an audit log does count), and it is not equivalent. Compile errors and
type errors are not survivors. A timeout counts as killed; check one by hand on a slow suite.

| § | Class | Default |
|---|---|---|
| 1 | A mutant survives on an executed line | high on money, auth, tenant, limits; else medium; low on formatting |
| 2 | A boundary: `>` against `>=` survives | high on money, quota, dates |
| 3 | An error path runs, its handling removed, nothing fails | high on payment, auth, writes |
| 4 | A whole body emptied or fixed to a constant, nothing fails | high when it writes, sends or charges |
| 5 | Several tests run the line and every mutant on it survives | medium |

For each: which test ran it, what does that test assert, and is the boundary value in any input? Surface at most one survivor per line, in this order: boundary, logic,
return value, statement. Money, auth and tenant lines first. The rest is `Live, unreviewed (n)` with the command that goes on.

## Equivalent mutants: five checks

Dismiss a survivor only when all five find no difference, and write the reason. One not run: **Unconfirmed**.
1. **Type:** can this type give another value at all?
2. **Reach:** can an input arrive where the two differ, past the guards above?
3. **Use:** is the value returned, stored or sent, or only logged?
4. **Meaning:** do both compute the same over the inputs that can arrive?
5. **Input:** try to write the input that tells them apart. If you can, it is the missing test.

## Evidence row

`/test-fix` and `@test-reviewer` read this, one per killed survivor ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Evidence block (testing)):

```text
mutant-kill  src/pricing.ts:42  EqualityOperator `total > threshold` → `total >= threshold`
  lane:      StrykerJS 10.0.0 + vitest-runner · npx --no stryker run --mutate src/pricing.ts:42-42 --reporters clear-text,json
  before:    Survived; ran: pricing.spec.ts › "discounts above the threshold"
  after:     Killed by pricing.spec.ts › "no discount at exactly the threshold"
  siblings:  4/4 non-equivalent killed on :42; equivalent 0
  restore:   n/a (tool sandbox) | manual-seed: git diff --exit-code → clean
  verdict:   proven (oracle)
```

The new test must also kill the other non-equivalent mutants on that line (V66).

## Output

```
mutation-probe: base 8f3c2a1 · StrykerJS 10 (vitest-runner) · 6 files, 41 lines (12 skipped)
Mutants 48 · Killed 37 · Timeout 2 · Survived 5 · NoCoverage 2 · CompileError 2 · Equivalent 2
Score: (37 + 2) / (37 + 2 + 3 + 2) = 88.6%, equivalents and compile errors left out
1. src/pricing.service.ts:42                                          [report-with-fix]  high
   § 2 `total > threshold` → `>=` survived; ran: pricing.spec "discounts above threshold". No test sends the threshold.
   Add: expect(calc(100, 100)).toBe(0).
HAND TO coverage-gap: src/legacy-fee.ts:120 (NoCoverage)
Class coverage: § 1 checked (5 → 2) · § 2 checked · § 3 checked · § 4 checked · § 5 N/A (no per-test data)
```

A survivor always carries its `path:line`, the change made, the tests that ran it and the assertion that would kill it. A score always carries its formula and what it leaves out.
StrykerJS: `(Killed + Timeout) / (Killed + Timeout + Survived + NoCoverage)`; PIT: `killed / all`, and test strength `killed / (killed + survived)`; gremlins: `killed / (killed + lived)`.
Per file, the lane is `harness-measured`, `manual-seed` or `blocked (<reason>)`. No row without the restore check. A comment that switches mutation off is a claim: run without it in a
scratch copy. A high row is confirmed by a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md), [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 41); alone, do that
pass yourself and tag it `self-verified`. `@test-engineer` or `/add-test` writes the killing test. Docs-only and rename-only diffs need no run.
