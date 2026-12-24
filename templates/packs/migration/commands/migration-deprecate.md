---
description: "Record that a V1 feature will never be ported. Needs an Accepted ADR and a computed check that nothing in V1 still calls it. Permanent; for a feature you may come back to use /migration-park."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /migration-deprecate <feature-id> --adr=<NNNN> --reason="<text>" [--tenant-impact=<low|medium|high>] [--symbol=<name> …]

For a V1 feature the product dropped, a workaround V2 does not need, or one nobody uses. Hard to port is not a reason (`/migration-park`). Present in V2 in another shape is `composes`, not this. There is no way back: a changed mind is a new ledger row.

## 1. Is it really dead? Count, do not trust the ADR

`--symbol` names what the feature exposes (controller, job, command, route name); needed unless `ai/migration/reachability/<id>.md` has a `symbols:` line. Count on the pinned commit, never on the live checkout:

```bash
PIN=$(awk '/^[ \t]*- id:/{f=($3=="<feature-id>")} f&&/v1_commit_pinned:/{print $2; exit}' ai/migration/ledger.md)
[ -n "$PIN" ] || { echo "HALT: the row has no v1_commit_pinned: pin V1 before deciding it is dead"; exit 2; }
SNAP="$(mktemp -d "${TMPDIR:-/tmp}/deprecate.XXXXXX")"; : > "$SNAP/stamp"
GIT_OPTIONAL_LOCKS=0 git -C "<v1-root>" archive "$PIN" | tar -x -C "$SNAP"
~/.claude/scripts/migration-reachability.sh --compute <feature-id> --symbol=<name> [--symbol=<name>…] \
  --v1-root="$SNAP" [--infra-root=<v2-deploy-dir>] [--telemetry=<access-log or APM export>] > "$SNAP/reachability.md"; echo "compute exit $?"
find "<v1-root>" -newer "$SNAP/stamp" -type f -not -path '*/.git/*' | head -3      # must print nothing
```

Exit 4 is a blocked axis: halt. Any axis `yes`: it is alive; print the callers and halt. Then the ADR names each caller and its replacement, or the feature is ported. No traffic export means `n/a (unwired)`, never `no`.

## 2. Halt and write nothing unless

- `ai/decisions/<NNNN>-*.md` exists, is about this feature, and its Status is `Accepted` (any case), nothing else;
- the reason is at least one sentence;
- with several tenants, `--tenant-impact` is given (who used it, who was told);
- no active row has `composes: [<this id>]`, and rows whose `depends_on` names it are settled first.

## 3. Write together, or not at all

1. The row: `status: deprecated`, `deprecated_at`, `deprecated_by`, `deprecation_adr: ADR-<NNNN>`, `deprecation_reason: |`, `tenant_impact`, `v1_path` kept, `v2_path: <unmapped>`.
2. `ai/migration/reachability/<id>.md`: the output above; then `~/.claude/scripts/migration-reachability.sh --lint <feature-id>` must exit 0 (it counts every `no` again).
3. `ai/migration/deprecated/<id>.md`, never edited later: ADR, reason, tenants (level, which, told when), the date V1 stops serving it, what users do instead, features that depended on it or replace it.
4. `_history.md`: `<ts> | deprecate | <id> | adr: ADR-<NNNN> | tenant-impact: <level>`.

Plan, phase and gate skip the row; `/migration-final` checks its ADR; `/migration-status` lists it apart; `/migration-rollback` does not bring it back.

Output: id, ADR, impact, V1 end date, dependent features, files.
