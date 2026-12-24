---
description: "Run one phase of the migration plan: audit each feature against V1, port what is missing, prove it, update the ledger, then the phase gate. Modes: audit only, or a chain through every row. /migration-fast does the same in parallel."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
disable-model-invocation: true
---

# /migration-phase <N> [--audit-only | --chain [--heavy]] [--feature=<id>]

Needs the ledger and `ai/migration/plan.md`. Audit first; a row moves only when its audit says `parity-clean`, or an accepted ADR, a park or a deprecation covers it. Read `.claude/rules/migration-discipline.md` and `ai/patterns/migration-guardrails.md` first.

| Mode | What runs |
|---|---|
| none | per feature: audit, port, verify, ledger; decisions go to the user |
| `--audit-only` | snapshot and audits only; rows stay `unverified`; ends with the phase summary. Next: `/draft-phase-adrs <N>` (it writes the index a chain needs, also when no ADR is due), then `--chain` |
| `--chain` | `/find-and-fix <id>` row after row, in `depends_on` order |
| `--chain --heavy` | `/port-feature <id> --heavy --unattended` for every row, after the ADRs are accepted |

`--feature=<id>` runs one row. `--stop-on-halt` is on in a chain; `--no-stop-on-halt` goes on and lists the halts at the end.

## 4-0. Snapshot, once, before the first write in any mode

`/migration-rollback <N>` restores from this folder and nothing else makes it.

```bash
SNAP=".claude/backups/migration-phase-<N>-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$SNAP"
git status --porcelain -- <v2-root> ai/migration > "$SNAP/v2-dirty.txt"      # must be empty, else halt: a dirty tree cannot be rolled back to
git rev-parse HEAD > "$SNAP/v2-head.txt"                                     # code is restored from git at this sha
cp ai/migration/ledger.md "$SNAP/ledger.md"
[ -f ai/migration/_history.md ] && cp ai/migration/_history.md "$SNAP/_history.md"
for d in audits perf-decisions contracts plans mapping; do [ -d "ai/migration/$d" ] && cp -R "ai/migration/$d" "$SNAP/$d"; done
printf 'phase: %s\nfeatures: %s\n' "<N>" "<ids in this run>" > "$SNAP/manifest.txt"
```

No command ever deletes it.

## Per feature, in plan order

### 4a. Stop unless
The ledger has the row; what it depends on is in V2 (or `--depend-on-v1` is written down); V1 is a clean tree; for a row whose `v2_path` is `<unmapped>`, `~/.claude/scripts/migration-detect-existing.sh . "<feature-slug>"` (from the V2 repository's root) is not `full`: then the row is wrong, so correct its `v2_path`.

### 4b. Audit
Dispatch [`parity-auditor`](../agents/parity-auditor.md), one per feature; never do it inline and never use a general search agent. Its prompt carries: id, V1 entry `path:line`s, V2 paths, the pin, the axes for this kind of feature, "read V1 line by line, trust no earlier audit, list every item, no `...`, `etc.` or `N+`", and the target `ai/migration/audits/<feature>.md`. The file's shape is on the agent's page; it opens with `auditor_agent_id: <the run id the dispatch returned>` and a `tier:` with its reason.
A tool with no agents follows the agent page itself and writes `auditor_agent_id: rule-only-mode/<tool>/<UTC>`; a row marked `revenue_critical` or `tenant_isolation` then needs a second pass by a person.
With no `tier:` the validator takes `trivial`: set it before the gate.

### 4c. Port

| Verdict | Do |
|---|---|
| `parity-clean` | go to 4e |
| `missing-in-v2`, `divergent` | `/find-and-fix <id>`; a heavy row `/port-feature <id> --heavy`, whose plan names each remediation |
| `intentional-break` | halt until the user accepts an ADR; its id goes in `intentional_break:` |

What each tier must produce: `migration-guardrails.md` § Required artifacts per feature. Rows that move stores: `ai/patterns/feature-port.md` § Rows that move stores.

### 4d. Verify again
Before a row moves, dispatch the auditor in verify-only mode with the first gap list: every gap closed, none new, none regressed, `gaps_in` equal to `gaps_closed`. Anything else halts: no ledger change, no commit.

### 4e. Prove
1. `~/.claude/scripts/validate-migration-artifacts.sh --feature=<id> --quiet` exits 0.
2. The parity tests pass against the pin; the run goes into `parity_runs[]`.
3. The fired rows of [`standards-gate.md`](../../../snippets/standards-gate.md) are closed for the V2 files, and each V1 guarantee on the audit's list has its V2 site.
A failure sets `status: failed`; go on to the next feature and return with `--feature=<id>`.

### 4f. Ledger
Write the row as `ai/patterns/migration-ledger.md` shows, with `ported_in_phase: <N>`, and one commit naming `gaps_in` and `gaps_closed`.

## End of the phase

1. Phase summary `ai/migration/audits/phase-<N>.md` (one line per feature; the gate reads it); in a chain also `phase-<N>-chain-report.md`: ported, halted, skipped, halt files.
2. `~/.claude/scripts/validate-migration-artifacts.sh --phase=<N>`. By eye: the diff under V1 is empty, and each parity suite runs in CI (one that skips without V1 is NOT-RUN).
3. Run `/migration-gate <N>`, except with `--audit-only`. A refused gate stops here; phase N+1 does not start.
4. A line in `ai/dynamic/changelog.md`. A gap seen on many rows becomes a proposed pattern.

## Before a chain

Halt when `ai/decisions/_phase-<N>-decisions.md` is missing (run `/draft-phase-adrs <N>`), an ADR in it is not `Status: accepted`, the tree is dirty, or `ai/migration/audits/phase-<N>.md` is missing. Skip parked and deprecated rows. A light row whose audit shows a P0, another repo, a contract break, a permission or a data write goes to `/port-feature --heavy --unattended`. A chain writes no ADR, merges nothing, and moves no cutover stage. Each halt is `ai/migration/halts/<feature>-<iso>.md`.

## Output

```
Phase <N> complete:
  Features: <Y> · already clean <A> · ported <B> · intentional breaks <D> (ADR) · halted <H> · failed <F>
  Audits: ai/migration/audits/ · Halts: ai/migration/halts/
  Gate: PASS | REFUSED

Next: <command>
```

with the three closing lines of `migration-guardrails.md` § What every run ends with.
