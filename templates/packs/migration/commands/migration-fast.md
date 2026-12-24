---
description: "Port every row of one migration phase in parallel, in dependency order, unattended: audits, ports by tier, phase gate, one report. Use after /migration-scan and /migration-plan when one command should run the phase; /migration-phase is the step-by-step form."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
disable-model-invocation: true
---

# /migration-fast <N>

Same audits, artifacts and gate as [`/migration-phase`](migration-phase.md); the rows run side by side and no one waits between steps. Its §§ 4a to 4f and `ai/patterns/migration-guardrails.md` hold here too. It has no audit-only mode (`/migration-phase <N> --audit-only`) and skips no heavy row (park one first with `/migration-park`).

| Flag | Effect |
|---|---|
| `--feature=<id>` · `--max-features=<N>` | one row · at most N |
| `--max-parallel=<N>` (4) · `--serial` | rows at once · one at a time |
| `--re-audit` | ignore saved audits |
| `--strict-clean` | a dirty V2 or V1 tree halts; by default it warns and goes on |
| `--no-gate` | leave out the last step |

## Steps

1. **Start.** Halt when the ledger is missing (`/migration-scan`), the plan is missing (`/migration-plan`), or phase N is not in it (list the valid ones). Take the snapshot of `/migration-phase` § 4-0; with a dirty tree say that a rollback will need a clean one. Skip `done`, `parked` and `deprecated` rows; `halted` and `failed` ones are tried again. Print `Phase <N>: <X> to do, <Y> done, <Z> parked or deprecated`.
2. **Audit every row**, `--max-parallel` at a time, one `parity-auditor` each with its own short block (`/find-and-fix` step 1 and `/migration-phase` § 4b). Reuse an audit whose `v1_commit_pinned` is the row's own pin and whose `auditor_agent_id` is real.
3. **Tier.** The higher of the audit's tier and the floor of `/find-and-fix` step 0. Trivial and standard: `/find-and-fix <id>`. Heavy: `/port-feature <id> --heavy --unattended`. An audit that could not read V1 is a halt note.
4. **Port in waves.** Wave 1 is the rows with nothing left to wait for, wave 2 what they free, and so on. In a wave the rows run in parallel, one agent each, and share nothing. Each does V2 inventory, port, compare again (`gaps_in` equal to `gaps_closed`), checks, one commit.
   A halt stops only its row (a P0, another repo, a user decision, an ADR nobody accepted, red checks, a gap with no destination) and is written to `ai/migration/halts/<feature>-<iso>.md`. A row waiting for it is written `dependency-blocked`. No ADR is drafted, nothing merged, no cutover stage moved.
5. **Gate:** `/migration-gate <N>`; its refusal is repeated in full.
6. **Report** to `ai/migration/audits/phase-<N>-fast-report.md` and the user, with a line in `ai/dynamic/changelog.md`.

The whole run stops only for step 1, or when the auditor itself fails three times on several rows (a wrong pin or root).

A second run is the normal way to finish: fix some halts, run it again. When more than half the rows halted, say that the step-by-step form suits this phase better.

## Output

```
/migration-fast <N> complete:
  Rows: <Y> · already done <s> · audited <X> (<c> reused)
  trivial <a> · standard <b> · heavy <h> · audit halted <d>
  Wave 1: <ok>/<total> · Wave 2: <ok>/<total>
  Ported <ok> · halted <n> · dependency-blocked <n> · failed <n>   (see ai/migration/halts/)
  Gate: PASS | REFUSED: <n> blockers

Not validated: <…| none, full suite ran>
Risks:         <… | none identified>
Revert:        git revert <first>..<last>

Next: /migration-fast <N+1> | fix the halts, then /migration-fast <N>
```
