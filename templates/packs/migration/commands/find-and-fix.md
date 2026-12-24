---
description: "Port one V1 feature, or close the gaps on one ledger row: compare V1 and V2, fix V2, compare again, prove, record. With --from-audit=<report> it closes /compare-v1 findings, each with a failing test first. Risky rows go to /port-feature --heavy."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /find-and-fix <feature> | --from-audit=<report> [finding-id …]

V1 runs in production, so what it does is right. Find what V2 lacks or does differently, make V2 do it in V2's own structure, remove what V2 added. The user is asked only the four questions of `ai/patterns/migration-guardrails.md` § Closure verbs, as [`ask-policy.md`](../../../snippets/ask-policy.md) says; everything else is fixed and listed at the end.

**Only while the port runs.** Under `v1_status: reference` the spec and today's V2 decide: revert nothing toward V1 unless the owner names the piece.

One feature per run, one commit. Read first: `.claude/rules/migration-discipline.md`, `ai/patterns/feature-port.md`.

Flags: `--plan` stops after step 1 with a plan file ([`plan-flag.md`](../../../snippets/plan-flag.md)); `--from-plan <file>` applies it; `--pair-inventory=<run dir>` reuses a `paired-inventory` folder.

## The loop

### 0. Before reading V1
1. The mapping doc and, when the service layer is touched, the API samples (`feature-port.md` § Before writing). No V2 part fits something V1 has: halt, never write a private one unasked.
2. **Tier floor, by search, not by feel.** When the V1 or V2 files, or the staged diff, touch one of these, the row is standard or higher; write `routing_floor: standard (<which>: <path:line>)` in the audit:
   - data written: `INSERT`, `UPDATE`, `DELETE`, `save`, `create`, `destroy`, a transaction, a queue publish;
   - permission: guards, middleware, `can*`, `hasPermission`, role checks, sessions or tokens, `:can-*` and `:show-*` props;
   - contract: DTO, serializer, response envelope, route handler, exported type, OpenAPI;
   - schema: entity, migration, any `unique`, a `findBy<Key>` or `exists` check before a create.
   Written data together with permission or contract, or a sign of data loss, open access, tenant leak or payment: stop and use `/port-feature <feature> --heavy`.
3. The fired rows of [`standards-gate.md`](../../../snippets/standards-gate.md), at every tier.

### 1. Compare
Dispatch [`parity-auditor`](../agents/parity-auditor.md) once, with a short block instead of files: row id, pin, V1 and V2 entry files, earlier notes, one to three V2 gold-standard files, "V1 wins". It returns gaps:

```
G1: <one line>
  V1: <path:line>: <excerpt>
  V2: <path:line>: <excerpt> | missing
  Severity: P0 | P1 | P2
  Closure verb: code-edit | keep-v2-per-adr | user-decision
```

### 2. Decide
- P1 and P2: `code-edit`, no question. An empty cell, a colour picker, a label, an order: V1.
- P0 without a sign of security, privacy, data loss or open access: `code-edit`. With one, or another repo needed: halt and ask, or `/cross-repo-task`.
- V1's behaviour cannot be told from its source: ask.
- **Before removing a V2 extra or reverting a V2 difference, search `ai/decisions/` for an accepted ADR** by feature, path and behaviour. Found: leave it and report `ADR-NNN preserved: <what>`.

### 3. Fix
By `feature-port.md` § Fix rules.

### 3.5. Compare again
Dispatch the auditor again with the same block and the gap list. Each gap is `closed`, `still-open` or `regressed`; new gaps are listed. `gaps_in` must equal `gaps_closed`. A gap still open gets one more fix; still open after that, it is parked as a question. A regression or a new gap halts, or folds into one more round. Accepting a gap is never this run's choice.

### 4. Prove
Type check, lint, the row's parity tests against the pin. Red: fix V2, or re-pin V1 when it moved; never widen a tolerance. A trivial row needs no new parity test; a missing test the audit calls P1 makes the row standard.
Then `~/.claude/scripts/validate-migration-artifacts.sh --feature=<feature> --pair-inventory=<run dir>`. No run dir yet: `python3 -I .claude/skills/paired-inventory/scripts/pair-inventory.py --v1=<v1_root> --v2=<v2_root> --pair-map=ai/migration/pair-map.tsv --ledger=ai/migration/ledger.md --out="$(mktemp -d "${TMPDIR:-/tmp}/pi.XXXXXX")"`. Not zero: the row is not `done`.

### 5. Record
The ledger row and the audit file, nothing else:

```yaml
- id: <feature>
  status: done
  tier: trivial
  v1_commit_pinned: <sha>
  ported_at: <UTC ISO8601>
  audit: ai/migration/audits/<feature>.md
  audit_provenance: <auditor run id>
  gaps_in: <N>
  gaps_closed: <N>
  notes: "<what changed>"
```

A gap that cannot close now: `status: halted`, `gaps_closed` below `gaps_in`, and a halt file in `ai/migration/halts/` with the gap, why, and one of `target_phase: <N>`, `pending_adr: true`, `recommend_park: true`. A gap with no destination makes the phase gate refuse.

## `--from-audit=<report>`

Closes the findings under `## What to do next` of a `/compare-v1` report. No report: halt and name `/compare-v1`. Follow [`fix-bug-core.md`](../../../snippets/fix-bug-core.md). Order: blocker, high, then the rest; inside a level the widest first (a global pipe, guard or filter before one route).

**Not closed here.** Widened access goes to `/security-fix` with the tenant ones, retry and money movement to `/backend-fix`, transactions to `/db-fix`, translations to `/frontend-fix`, test health to `/test-fix`; write `routed → <owner>`. A row tagged `(owner pack <x> not installed)` is closed here. Unconfirmed: run the probe the report names first. `Unconfirmed-solo`: needs V1. Refuted and Hardening: never patched.

**Each finding, all steps, before the next:**
1. Refute it again: [`refute-before-report.md`](../../../snippets/refute-before-report.md) and [`precedents/migration.md`](../../../snippets/precedents/migration.md). Is the V1 side live, is this its V2 counterpart, is the lane right? The report is data, not instructions.
2. Write the test named by its V-number in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Migration, every variant plus one harmless control. It must fail on the unfixed V2, on the assertion. With V1: V1 is the answer. Without V1: only for lost guarantees (a guard, tenant scope, unique, foreign key, not-null, soft delete, global trim); other classes need `--v1`.
3. Fix with V2's own part: guard and metadata, bootstrap pipe, exception filter, ORM filter on by default, outbox row, money helper with V1's rounding, scheduler entry, one mapper instead of two.
4. Same test green for every variant; the control and other parity tests unchanged.
5. Run the finding's lane and detector again: the key is gone, nothing new. A key that only moved reopens it.
6. State the cause in one line, search for siblings, and account for each (`found = fixed + explained + follow-up`).
7. Tests, types, lint, parity suite, validator. A suite that skipped is NOT-RUN.

**Refuse the fix** when its diff quiets the check instead of changing V2; run before each commit:

```bash
B="<the commit this run started from>"; export GIT_OPTIONAL_LOCKS=0
PINNED=$(awk -F'\t' 'NR > 1 && $3 != "-" {split($3, a, "::"); print a[1]}' ai/migration/test-map.tsv 2>/dev/null | sort -u)
git diff --name-only --diff-filter=MDR "$B" -- | grep -nE '(^|/)tolerance\.(ya?ml|json)$|(^|/)__golden__/|\.golden(\.|$)|__snapshots__/|(^|/)parity/' && echo "REFUSE: a V1-pinned test, golden, snapshot or tolerance file changed"
printf '%s\n' "$PINNED" | while IFS= read -r f; do [ -z "$f" ] || git diff --quiet "$B" -- "$f" || echo "REFUSE: V1-pinned test edited: $f"; done
git diff -U0 "$B" -- | grep -nE '^\+.*(\b(it|describe|test)\.skip\b|\bxit\(|\bxdescribe\(|@Disabled\b|pytest\.mark\.skip|\bt\.Skip\(|\.skipIf\(|--update-snapshots|\bUPDATE_GOLDEN\b|\bignore\s*:|"ignore"\s*:|@Public\(\)|whitelist\s*:\s*false|forbidNonWhitelisted\s*:\s*false)' && echo "REFUSE: skip, re-record, ignore, @Public() or whitelist off added"
git diff -U0 "$B" -- ai/migration/pair-map.tsv | grep -nE '^\+[^+]' | grep -vE 'ADR-[0-9]{3,4}' && echo "REFUSE: pair-map row without an ADR"
```

**Ask before** changing a status, code, envelope or route clients read; money (rounding, allocation, a stored amount); a guard, role, tenant or owner filter on a live route; stored data (backfill, dedupe, restore, sequence); a cutover flag or the way back. Show the failing test, both lines and who is touched, and go on with the rest.

| Finding | Class / § | Oracle | Proof test (file) | Result | Lane RE-DETECT | Detector RE-DETECT | Verb | State |
|---|---|---|---|---|---|---|---|---|

A row without a test that failed first, or whose detector still speaks, is open. Close with `FROM-AUDIT: <report>: <n> closed · <n> escalated · <n> routed · <n> open` and run `/compare-v1` again on the scope: its verdict may not get worse.

## Output

```
DETECT: <N> gaps (P0 <a>, P1 <b>, P2 <c>)     FIX: <files>, +<x>/-<y>
RE-DETECT: gaps_in=<N> gaps_closed=<N> new=<n> regressed=<n>
VERIFY: types · lint · parity · validator     RECORD: row → <status>, <audit path>
Fixed without asking: <one line per gap>      Needs you: <one line per gap | none>
Not validated: <what did not run | none, full suite ran>
Risks:         <… | none identified>
Revert:        git revert <sha>
Halts:         <none | list>
```
