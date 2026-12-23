---
name: parity-testing
description: "Pattern: proving V2 answers as V1 does. The five tolerance keys, which recipe fits which feature, what to compare and what not, and how a parity suite lies."
kind: ai-pattern
pack: migration
---

# Pattern: Parity testing

> **Hard rule.** Parity is shown by running V1's behaviour at the pinned commit against V2, with a stated tolerance per field. Reading both files is not a parity test, "about equal" is not a tolerance, and a suite that was skipped proves nothing.

**Not** for a feature only V2 has. When V1's output cannot be captured, add the capture first. Writing the suite: `parity-test-generate`. Judging one: `parity-proof-scan`.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Tests` and `§ Migration`)
>
> - **Test framework**: `<extracted>`
> - **Parity-test root, golden folder, fixtures**: `<extracted>`
> - **Recorded traffic**: `<extracted, or none>`
> - **How a test reaches V1**: `<extracted>`

## Tolerance

Each output field has one key in `<parity-test-root>/<feature>/tolerance.yaml`. There are five, and scripts read them by these names:

| Key | Meaning |
|---|---|
| `exact` | equal: ids callers use, statuses, codes, enum values, money unless the contract says otherwise |
| `structural` | the value may differ; the key is present, and null, exactly when V1's is |
| `numeric_tolerance` | equal within the bound written per path |
| `order_insensitive` | same items, any order, where no consumer reads the order |
| `ignore` | not compared; the contract says nobody reads it |

```yaml
exact:
  - $.id
  - $.error.code
structural:
  - $.created_at
numeric_tolerance:
  $.score: 0.001
order_insensitive:
  - $.tags
ignore:
  - $.x_request_id
```

- A field is `structural` or `ignore` only when two V1 runs differ on it. Run V1 against V1 first.
- Before "0 mismatches" counts, the comparator must report one planted mismatch per key in use, and count two different errors as a mismatch.
- Tightening is free. Loosening is a contract change: its own PR and an ADR, approved by someone else.

## Which recipe

| Recipe | For | Watch |
|---|---|---|
| **Golden master**: V1's recorded answers for a list of inputs | the same input always gives the same answer | cover each happy path, error, edge and rule; negative, zero, empty, last status |
| **Replay** of recorded traffic | almost everything; production has shapes nobody wrote down | remove personal data where it is recorded; refresh when V1 is deployed |
| **Property**: V1 and V2 agree on generated input | money, sorting, parsing, totals | inputs like production's, not only small ones |
| **Shadow**: V2 gets a copy of live requests | read paths before a canary | V2 must not write, mail or charge; plan the load |
| **Two-store comparison**, on a schedule | writes to both stores | map names first; skip rows younger than the copy delay; no schema change meanwhile |

```pseudo
for each file in <parity-test-root>/<feature>/inputs:
  golden = read(__golden__/file)          // recorded from V1 at the pin
  assert tolerant_equal(v2(read(file)), golden, tolerance.yaml)
```

The case count shows effort, not reach: list V1's branches and which case takes each side.

## What to compare

**Yes:** every output field on every path; status, code and shape of errors; rows written, messages sent, outside calls and their content; cache entries cleared; log fields and metrics another system reads; p95 and queries per call no worse than V1.

**No:** internal helpers, wording of human log lines, stack traces, pool sizes, the SQL text when results are equal.

## How a parity suite lies

- The golden file was updated to V2's answer. A golden changes only when V1's pin does.
- Both sides use the same mock, so they always agree. Use a real test database and HTTP server.
- It needs `V1_REPO_PATH` and no CI job sets it: every test is skipped and the build is green.
- The comparison checks the status only, or ignores the field that differs.
- The tolerance grows a little with every red run.
- The recorded traffic is months old.
- A test that comes and goes: usually time, chance or an outside call the contract never named. Name it, then fix or tolerate it.
- "Shadow will catch it": shadow runs after the deploy. Run the suite in CI before the merge as well.

The suite is deleted with V1.
