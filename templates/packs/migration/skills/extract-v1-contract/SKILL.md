---
name: extract-v1-contract
description: "Use when a V1 feature is about to be ported, or parity tests showed something its contract missed: writes what V1 really does (inputs, outputs, effects, rules, bugs) to ai/migration/contracts/, every claim with a line of V1 at the pinned commit."
kind: skill
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# extract-v1-contract

Writes `ai/migration/contracts/<feature>.md`: what V1 **does**, not what it should do. V2 is built from this file, not by copying V1.

## How much, by tier

Read `tier:` on the ledger row; missing means `trivial`.

| Tier | Contract |
|---|---|
| trivial | none: the audit says what changed and why no contract |
| standard | Inputs, Outputs, Known V1 bugs |
| heavy | all nine sections |

A bigger contract than the tier needs the user's word on the ledger row. Over 500 lines: split the feature, one ledger row each. Not a feature but plumbing (logging, error envelope): it moves as foundation work, without a contract. No V1: nothing to extract.

## Steps

1. **Pin first.** The row's `v1_commit_pinned`, or V1's HEAD written on the row now. Read V1 only from a snapshot of that commit, never from the live folder:

   ```bash
   RUN="$(mktemp -d "${TMPDIR:-/tmp}/v1-contract.XXXXXX")"; mkdir "$RUN/v1"; export GIT_OPTIONAL_LOCKS=0
   git -C "<v1-root>" archive "<pin>" | tar -x -C "$RUN/v1"      # V1 in a subfolder of its repo: "<pin>:<subfolder>"
   python3 -I .claude/skills/paired-inventory/scripts/pair-inventory.py --v1="<v1-root>" --pin="<pin>" --v2=. --pair-map=ai/migration/pair-map.tsv --out="$RUN/pi" > "$RUN/candidates.tsv" 2> "$RUN/ledger.txt"
   ```

   No V1 tree: use fresh rows from `ai/migration/v1-inventory/`; whatever needs V1's code is written `UNREAD (no V1 tree)`.
2. **Seed from the rows** in `$RUN/pi/v1/*.tsv` for this feature's files and paths: routes, rules, settings → Inputs; errors → Outputs; guards and scopes → Inputs and Invariants; effects and schedules → Side effects; enums and tables → Outputs and Invariants; money → Business rules. A row is a lead: open its line, confirm the text, then write. A blocked lane seeds nothing: read that part by hand.
3. **Read from the entry point down**, every file whole, to each database, network, queue, cache and file call, each permission check, and the response. Write down every condition (commented or not), every error path with its trigger, status, body and what was already done before it, every effect, every use of time, randomness or outside state.
4. **Read V1's tests.** What code handles and no test covers is where ports break.
5. **Read the history**: `git log --follow -p` on the entry and its files. The odd-looking condition is often an old fix; hotfixes matter most.
6. **Read open and closed bugs** for the feature.
7. **Read telemetry** when there is any: p50, p95, p99, error rate, load, queries per call, and about 100 anonymised real inputs.
8. **Find who uses it**: search every caller of the symbol or route. Which keys do they read, do they rely on order, on null or on an exception?
9. **Write it** with `references/contract-template.md`. Read `ai/migration/_v2-anchors.md` for V1's root, the shared parts V2 already has and its layers; for a screen add fields, buttons, query parameters, permission per button and lifecycle.
10. **A second reader** reads V1 beside it, looking for what is missing: a log line another system parses, a branch only one test touches, an old fix with no comment.
11. **Ledger**: `state: In-progress`, `v1_commit_pinned`, `contract: ai/migration/contracts/<feature>.md`. When V1 changes a cited file, extract again at the new pin; never patch lines by hand.

## Every claim

The path and line at the pin, **and the line itself**:

```
- Rule-003: no discount under 50. `Reports/views.py:217`: `if order.total < 50: return None`
```

"Validates input" with no line is not a claim. A line that does not say what the claim says is worse than none.

## Check, then report

Open five citations at random, and every one under Outputs; each error path has trigger, answer and effects; each outside call has its shape, timeout and retry; run `bash ~/.claude/scripts/validate-migration-artifacts.sh --feature=<feature>` where it is installed. Say what was not run and why.

## Stops

- No pin, or V1 read from the live folder.
- A claim without its line, or copied from a row nobody opened.
- V1 changed for this feature after the pin: V1 is what V2 is measured against.
- "Too small for a contract" is decided by the tier, never by feeling.
