---
name: parity-proof-scan
description: "Use when asked whether parity with V1 was really proven, or to review a port's tests: pinned tests skipped or re-recorded, V1 branches no case reaches, V1 bugs changed with no record, suites that never run in CI, comparators told to look away."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: parity-proof-scan

"Parity is green" is a claim about evidence. This grades the evidence, never the code.

## Run it

`bash <this folder>/scripts/parity-proof-scan.sh <v2-root> <v1-root> <migration-dir>`, with `BASE=<the port PR's base>` (default: the merge base with main), `EVID=<folder of CI logs and coverage>`, `GATES_TSV=<gated-suites.tsv>` when testing's `suite-execution-scan` ran, `TI=<path>` when `test-integrity.py` is not in V2's `.claude/scripts/`. Lines `PF1` to `PF5` feed §1 to §5; the rest are raw hits. `PF1 blocked` means no base; `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

By hand: the diff of every V1-pinned test and golden, each corpus beside the V1 function it drives, each contract's "Known V1 bugs", the CI job that runs the parity suite, each tolerance file key by key.

## When it is a finding

1. The test, golden, corpus or tolerance backs a claim: a ledger row, `test-map.tsv`, a contract, or the merge gate.
2. It comes from V1: recorded there, driven by it (`V1_REPO_PATH`), or naming a V1 entry.
3. It is really weaker, and this change made it so.
4. No record. An **earlier** PR of its own with an ADR and `changes_baseline`, or a test moved 1:1 with a `test-map.tsv` row, is the clean case.

## The classes

Ask each of every pinned test, corpus, contract, CI job and tolerance key.

1. **Pinned tests changed, skipped or re-recorded** (PP-1) in the port's own diff: also a file excluded in a config, or a golden moved from V1's 4.10 to V2's 4.11. Compare the new value with what the V1 test asserts. CRITICAL; HIGH for coverage alone (more than 5 points down, or fewer tests run). Proof V386: the base's pinned set, unchanged, against the PR's code.
2. **V1 branches no case reaches** (PP-2). List the conditions of the V1 function the corpus drives (the script reads numeric ones: read text matches, null checks and enum switches yourself); each side needs a case. Thirty inputs is a count, not reach. No V1 entry named: reach unknown, ask for V1 coverage. HIGH on money or state, else MEDIUM. V387.
3. **A V1 bug fixed or ported with no record** (PP-3). V2 differs from V1 on a contract path, for better or worse, while Known V1 bugs says "none". MEDIUM; HIGH when a client depends on V1's shape. V362 or V358 plus the empty record.
4. **The parity suite never runs** (PP-5, owner testing). Follow the variable that gates the suite through every hop to the CI **job** that runs those files: another job setting it does not count, and the log must show more than 0 run. HIGH, `→ testing` when that pack is installed, else tagged `testing-class (owner pack testing not installed)`. Every parity claim on those files is NOT-RUN. V388.
5. **The comparator looks away** (CO-4). An ignored key on which two V1 runs do not differ, or no V1-against-V1 run at all; a total, status, id or count is never noise. Endpoints compared by status only; `structural` hiding null against missing; two errors counted as a match; a key added with no ADR. HIGH when it hides money, status or an id, else MEDIUM. V385: one planted mismatch per key.

## Output

First line when it applies: `Parity claims: NOT-RUN: <suite> (<helper>, <job>:<line>)`. Then one line per finding, standing alone, opening with its full path:

```
v2/test/parity/ignore.json:4  §5 HIGH  ignores every `state`, so no status difference can be reported; no V1-against-V1 run exists. Proof V385. Fix: remove the key.
```

Then all five classes: `checked (k candidates → m)`, `N/A (reason)`, `blocked (reason)`, `→ testing (k)`, `Unconfirmed-solo (k)`.

The behaviour a hidden field carries goes to its own detector. Tests about V2 only: the testing pack. Mutating V1 to test the corpus: testing `mutation-probe`.

## Stops

- An agent's summary is never evidence: the CI log, the JUnit file or the runner's own summary is.
- Any parity claim that is NOT-RUN caps the verdict at GO-UNVERIFIED.
- Refute each candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. High and critical rows need a second reader; alone, a second pass, tagged `self-verified`.
- Solo mode never says GO; §2 and §3 are `Unconfirmed-solo` without V1.
- Edit, re-record and un-skip nothing. Trigger no CI.
