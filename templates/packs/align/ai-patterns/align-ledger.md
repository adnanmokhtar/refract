---
name: align-ledger
description: "Pattern: Align ledger (the states a finding moves through and the row format the validator parses)"
kind: ai-pattern
pack: align
---

# Pattern: Align ledger

> **Hard rule:** every finding has exactly one row in `ai/align/ledger.md`, and its update is in the same commit as the fix. **The row must open with `- id: A<digits>`**; a blank line ends it. `~/.claude/scripts/validate-align-artifacts.sh` skips any other shape, and a clean run over rows it cannot read is worthless: zero readable rows is a halt.

Use it for a sweep of more than about ten findings, more than a day, or more than one person. `/align-recheck` keeps its state in commit messages instead.

> **Project-specific block** (filled by setup)
>
> - **Ledger path**: `ai/align/ledger.md`
> - **Update cadence**: every commit that closes a finding
> - **Owner**: `<extracted>` (default: `_extracted-codebase.md § Owners`)

## State machine

```
detected ─/align-plan→ planned ─/align-phase, -fast, --from-audit→ in-progress ─ladder PASS→ fixed
fixed ─ trivial, standard: gate PASS ────────────→ verified
      └ heavy: pending-review ─reviewer_approval─→ verified
```

| Side state | Means | Leaves by |
|---|---|---|
| `halted` | a step or halt fired; `ai/align/halts/<id>.md` says where to go | cleared → `in-progress`, or parked |
| `routed` | another command closes it; `routed:` names it. No commit | terminal here |
| `pending-approval` | VC, `approval` empty. No commit | a person fills it → `in-progress` |
| `pending-ratification` | the oracle is T2g | a person ratifies the line → `detected` |
| `parked` | put off with a reason, a blocker, a date and the state to return to | `/align-unpark` |
| `refuted` | the verifier cleared it. No commit | terminal |
| `archived-pre-existing` | the search ran, matched files and found 0: someone else fixed it. No commit | terminal |
| `archived-deprecated` | a person decided not to; needs `adr: ADR-NNN` and a line in `ai/align/_history.md` | terminal |

**Illegal:**
- `detected → fixed` with no commit; `halted → verified` with no `fixed` between
- `pending-review → verified` with `reviewer_approval` empty
- `pending-approval` moving on with `approval` empty or written by an agent
- `pending-ratification → in-progress` while the line is still inside generated markers
- `parked → fixed` with no `/align-unpark` line in `ai/align/_history.md`
- a commit on `routed`, `refuted` or `archived-pre-existing`; `refuted` turned into `archived-pre-existing`
- `archived-deprecated` with no `adr:`

## Record format

```yaml
- id: A047
  al_class: AL-11                  # AL-01 … AL-34 (align-detect § The class ledger)
  class: reinvented-wrapper        # old name, still read
  oracle: 'lint/rules.mjs:18 "request → use @acme/net"'   # <path>:<line> "<quote>" | <tool>:<rule-id>
  oracle_tier: T1                  # T1 | T2 | T2g
  owner: align                     # align | ui-ux | code-quality | frontend | backend | security | performance | database
  scope: [apps/web/src/billing/export.ts]          # every file the fix may touch
  evidence:
    - apps/web/src/billing/export.ts:4             # each must resolve at HEAD
  closure_verb: replace-with-shared                # one of the 21
  shared_equivalent: packages/net/src/index.ts     # replace-with-shared, dedupe
  idiom_cited: packages/net/src/index.ts:1         # functional verbs that add lines
  proof_class: EQ                                  # EQ | VC | FN
  approval: ""                                     # VC: <name>@<iso>, a person only
  detector: wrapper-adoption-scan §1
  detector_cmd: "rg -n \"from ['\\\"]request['\\\"]\" apps/web/src"    # run again as written
  routed: ""                                       # the closer and audit id
  tier: standard                                   # trivial | standard | heavy
  tier_reason: "1 file; T1 rule; equal defaults"
  status: verified
  phase: 2
  detected_at: 2026-10-18T09:12:00Z
  gaps_in: 1
  gaps_closed: 1                                   # equal to gaps_in before `fixed`
  commit: <sha>
  proof: "V400 V391 V392 — ai/align/runs/ladder-A047.json"
  notes: |
    one or two lines
```

A phase resumed after its oracle changed (`/align-phase <N> --start-from`) also has a line `phase_base: <N> <sha>` above the rows; the gate counts from that commit.

**Required fields per state** (each adds to the one before):

| State | Adds |
|---|---|
| `detected` | `id`, `al_class` (or old `class`), `oracle`, `oracle_tier`, `owner`, `scope`, `evidence`, `detector_cmd`, `tier`, `tier_reason`, `detected_at` |
| `planned` | `phase` |
| `in-progress` | `closure_verb`, `proof_class`; `idiom_cited`, `shared_equivalent` or `approval` where the format says |
| `fixed` | `gaps_in`, `gaps_closed` (equal), `commit`, `proof` |
| `pending-review` | `impact_analysis_path` |
| `verified` | `reviewer_approval` on heavy rows; search clean and CI green at `commit` |
| `halted` | where it goes, in `notes`; `ai/align/halts/<id>.md` |
| `parked` | `parked_at`, `parked_reason`, `parked_blocker`, `parked_unpark_after`, `prior_status`, `prior_phase` |
| `routed` | `routed: <command> <audit id>`, `owner` |
| `pending-approval` | `proof_class: VC`, the images' path in `notes` |
| `pending-ratification` | `oracle_tier: T2g`, the question in `notes` |
| `refuted` | `bucket: refuted`, `refuted_gate`, a reason in `notes` |
| `archived-pre-existing` | the search line (`matched N files · 0 hits`) |
| `archived-deprecated` | `adr: ADR-NNN` |

A parked row without `prior_status` and `prior_phase` can never come back.

## Legacy class names

Older rows carry only `class:`; `align-detect` § The legacy class map translates them. An open row with an owner class (`silent-catch`, `unhandled-io`, `dead-code`, `duplicated-logic`, `over-abstraction`, `solid-violation`, `clean-code`, `performance`, `security`) becomes `routed`; it is never closed here.

## Who writes

`/align-scan`: `detected`, `pending-ratification`. Plan and replan: `phase`, `planned`. Phase, fast and `--from-audit`: `in-progress` to `fixed`, or a side state. Gate: `verified` and one line in `gate-history.md`, only on PASS. Park, unpark and promote-tier: one row. Status and final write no row.

## Drift detection

The ledger can be wrong. Halt on: `fixed` with no commit carrying its id; a commit whose id has no row; several commits on one id; `routed` set while `status` is open; an `approval:` filled in the fix commit.
