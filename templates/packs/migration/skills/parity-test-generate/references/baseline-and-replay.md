# Registering the baseline, replay and shadow

Open this at step 10, or when real traffic is replayed.

## Register

Once green, so gate G14 keeps guarding V2 against V1's answers:

```bash
bash .claude/scripts/baseline-capture.sh register --id=parity-orders --kind=characterization \
  --engine=migration/parity-test-generate --scope='<v2-root>/orders/**' \
  --command='node scripts/parity/capture-v1.js --feature=orders --inputs=tests/parity/orders/inputs --outputs="$REFRACT_BASELINE_OUT"' \
  --harness=tests/parity/orders/inputs,scripts/parity/capture-v1.js --tolerance=tests/parity/orders/tolerance.json \
  --artifact=tests/parity/orders/__golden__ --compare=golden --cadence=pr --no-capture
```

- The command is the recording script pointed at V2, one output per input name.
- `--no-capture` is required: without it V2's own answers replace V1's.
- The gates read JSON only: copy `tolerance.yaml` to `tolerance.json`, the same five keys, each time it changes.
- `python3 .claude/scripts/behavior-diff.py --gate=G14 --entries=parity-orders` runs it now: 0 pass, 1 fail, 3 unverified (never a pass). Use it for calibration and for the row's `parity_runs`.
- A case that must differ is named in an acceptance criterion: `changes_baseline: ["parity-orders/<case>"]`. A rewritten golden with no such line fails `test-integrity.py`.

## Replay

Save `<parity-test-root>/<feature>/replay/<date>/<NNN>.json` as input plus V1's output: 1,000 or more for a busy feature, 100 or more for a quiet one, anonymised where they are taken; refresh weekly or when V1 ships a change to it. The test runs V2 on each and compares with the tolerance file.

## Shadow and dual write

Hand the infrastructure one comparator: same tolerance file, a match and a mismatch counter per feature, the anonymised pair logged on a mismatch, and an alert at 0.1% held for an hour. The shadow must cause no outside effect.
