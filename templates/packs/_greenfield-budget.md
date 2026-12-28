# Greenfield exposure budget

Two counts per pack that may not **grow**. No rule can call one instance wrong by itself; "more than last time" is exact.

- Regenerate: `bash scripts/validate-pack-consistency.sh --record-budget`.
- Shrinking is allowed and WARNs until re-recorded, so a repair lowers the number for good.
- A pack with no row, a missing section and a deleted file all mean budget 0: removing this file turns every instance red.
- These are measurements, not blessings, so no line carries a reason. The two ledgers of read and accepted defects are `_fallback-baseline.md` and `_topics-strategy-baseline.md`.
- **Its limit**: one repaired and one broken in the same pack cancel out and stay green.

## Zero-delivery topics

Topics whose `fallback:` is the literal `stub-from-sections`: a project with no signal gets headings and nothing under them. Check 3b gates two shapes of it; this count holds the third, a `sections:` list
with no artifact of that name in the pack, which fires neither rule.

```
backend                  9
```

## Boundary-loss outside agents

`_examples/` files that lost the "whose job is this not" block their source carries, among `commands`, `skills`, `ai-patterns` and `rules`. For `agents` every source has the block, so there check 8b fails
outright; elsewhere it is not universal, so the loss is counted.

```
(none)
```
