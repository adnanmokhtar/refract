---
purpose: The whole contract of an alignment sweep. Scope, tiers, proof classes, the 21 verbs, the 11 halts with their validators. Read when a sweep runs.
---

# Align discipline, in full

The rule is `.claude/rules/align-discipline.md`; this page adds the detail a sweep needs. Row schema and states:
`ai/patterns/align-ledger.md`. Guards, thresholds, merge gates and named anti-patterns: `ai/patterns/align-guardrails.md`.

## Scope

**Align enforces conventions the project already declares.** The declaration is the **oracle**: a rule at `error` in the resolved lint
config of a package CI lints (T1); a line a human wrote in `ai/conventions.md`, an ADR, CONTRIBUTING, the design-system docs or
`ai/glossary.md` (T2); the token set; a named wrapper or helper. Every row carries `oracle:` (the quote or rule id) and
`oracle_tier:`. A quote that cannot be found is AL-01: drop the row.

Not an oracle:
- **A majority.** A shape nothing declares is a split (AL-02): a proposal for a human, 0 ledger rows, whatever the share.
- **A generated line** (T2g: text inside `refine-enriched` markers, `codebase-profile.md`, `_extracted-*`). Its sites wait at
  `pending-ratification` behind one confirmation per rule. A category marked `[CONTESTED: …]` is AL-02.
- **A stale document** (AL-04). When nearly every site and the newest files follow the other shape, the row is "doc stale".

**Align owns** oracle checks (AL-01–04), wrappers and imports (AL-11, 13, 14, 15, 22), names and layout (AL-16–19), suppressions and
ratchets (AL-29–32) and the sweep itself (AL-33, AL-34); `align-detect` holds the table of all 34 and the legacy names. It closes
another owner's row (tokens AL-05–10 and 12, layers AL-20/21, i18n and a11y AL-26–28) only on a T1/T2 oracle and an exact swap (EQ).

**Routed, never closed here** (`routed (<command>)`):

| Class | To |
|---|---|
| security | `/security-fix` |
| performance, data | `/perf-fix`, `/db-fix`; without them, only an idiom the oracle names, with a baseline **measured** by a failing-first test |
| error handling, dead code, a diverged copy, SOLID, complexity | `/quality-fix` |
| new copy, catalog defects | `/frontend-fix` |
| an envelope or error shape against a declared contract | `/backend-fix`; with no declared contract `/polish` |
| a token, state or wrapper that does not exist | `/polish`; a capability the wrapper lacks `/unify-surfaces` |
| layer rework · a wire, DB, env or generated name · a V1→V2 port · a behaviour bug | `/optimize` · `/refactor` + ADR · `/migration-*` · `/fix-bug` |

## Required artifacts per finding: tiered floor

### Tier classification

| Tier | Any one promotes | Required |
|---|---|---|
| **trivial** (default) | nothing below | ledger row, edit, the proof its class needs |
| **standard** | 3–10 files, a cross-module symbol rename, an exported name, a T1 rule newly enforced across a package | + one paragraph in `notes` |
| **heavy** | a cross-package boundary, a public API, a symbol removed that others use, > 10 files, an auth / permission / tenant wrapper, a VC row on a shared component | + every consumer at `file:line`, + `reviewer_approval: <name>@<iso>` before merge |

Scan sets `tier:` and `tier_reason:`. A person may upgrade any time; a downgrade needs one line in `notes`.

## Proof classes: EQ, VC, FN

- **EQ, exact equivalence.** The value is equal in every theme, in one property family, with one semantic candidate; or the
  wrapper's defaults reproduce the raw call; or the literal equals an existing catalog value whose key resolves in every
  locale; or a rename touches no wire name. Proven by a **zero** computed-style or compiled-CSS diff (V394, V396). No harness:
  `[report-with-fix] (static EQ)` with the probe written out.
- **VC, visible change.** A snap to the nearest token, a wrapper with other defaults. Proven by a visual diff at
  `maxDiffPixels: 0` **and** `approval: <name>@<iso>` written by a human (V407). An agent never fills `approval:`; never under
  `--safe-only`.
- **FN, functional.** A verb that adds a declared idiom (`add-gate` with the declared `<Can>`). Proven by a behaviour test as the
  role that must not see it (V401), failing first.

## Anti-bloat rules

Code edits are the deliverable. The verdict is convention parity, not plan execution. Definitions: `align-guardrails.md` §
Anti-bloat merge gates.

## Realism guards

Scope cap, batch ceiling, skip-list, mechanical-red short-circuit, oracle-absence fallback, dirty tree, flaky-test quarantine,
large-file sampling (`align-guardrails.md` § The eight realism guards). A guard reduces what was examined and **prints a line**; it
never turns a failure into a pass.

## Per-finding audit: 11 hard halts

A halt writes the row and the action to `ai/align/halts/<row-id>.md`, and the row does not advance until it is cleared.

1. **No evidence:** empty, a `<path:line>` that does not resolve, or a line without the fingerprint. `check_evidence_resolves`
2. **Hand-waved enumeration:** `etc.`, `...`, `several places`, `N+ duplicates`. List each `<path:line>`. `check_no_handwaves`
3. **No oracle, or one that does not resolve** (AL-01). Drop the row. `check_oracle_cited`
4. **A verb outside the 21.** Structural (5): `remove`, `inline`, `dedupe`, `rename-comment-out`, `replace-with-shared`. Functional (16):
   `add-gate`, `parameterize`, `escape`, `move-to-secrets`, `add-validator`, `parallelize`, `batch`, `project-columns`, `add-index`,
   `cache-with-explicit-ttl`, `extract-to-shared`, `split-extract`, `inline-magic-to-named-const`, `inline-filter-to-query`, `bump-dep`,
   `rename`. `check_closure_verb_in_vocab`
5. **Net-positive lines on a structural row.** Revert and redo. `check_net_lines_structural`
6. **A functional fix that cites no idiom.** The idiom is declared or built first (`decide-before-change.md` § 10).
   `check_added_lines_cite_idioms`
7. **Tests touched or behaviour changed:** any edit to a test, snapshot, fixture, the class's lint config or a baseline; tests fail; a
   count or coverage drops. No exception: a change that "needs" a snapshot update was not EQ. Gates `lock-paths`, `lock-count` (V408)
8. **Scope creep:** a file outside `scope`, or a removed line that is neither evidence nor the verb's footprint (AL-34).
   `check_scope_boundary`; gate `scope` (V392)
9. **A new abstraction:** a symbol the oracle does not name. `check_no_new_symbols`
10. **A reinvented wrapper:** `replace-with-shared` that adds a new helper, or a raw call that needs what the wrapper lacks.
11. **Unproven or wrongly closed:** no `proof_class`; VC without a human `approval:`; EQ with a diff; one before-value resolved to two
    after-values (AL-33); an owner's row closed here. `check_proof_class`, `check_vc_approval`, `check_owner_routed`; gate
    `consistency` (V393)

## Must

- **Build the oracle first** (`convention-oracle` § 0): `_extracted-idioms.md` → `codebase-profile.md` → `ai/conventions.md`. A missing file
  prints a line. No declaration at all: every class prints `N/A (no declared convention)`.
- **Read the source before flagging.** Rows you did not open are `Live, unreviewed`, never `checked`.
- **Refute before reporting:** `refute-before-report.md` § 10, conventions column, by a verifier that did not raise the row.
- **One finding per atomic commit,** subject `align/<phase-N>/<id>: …`, one committer. Update the ledger on every transition.
- **One way per pattern:** one before-value maps to one after-value across the run, unless the token map splits it by role.
- **Gap-count parity:** `gaps_in == gaps_closed`; a row that closes 7 of 8 is `halted`.
- **Say what did not run:** a tool absent, a rule that matched 0 files (V399), an `rg` exit 2 is `blocked` or `NOT RUN`, never zero.

## Must not

- **Modify the oracle in the alignment PR.** It changes by `/setup-project --refine`, an ADR, or the command that built a primitive,
  in its own commit. `check_oracle_unmodified`
- Let a judge turn FAIL into PASS; deterministic gates run first.
- Promote or demote a tier silently, or skip the ledger.
- Carry V1 patterns into a migrated codebase: V2's declared conventions win.
- Park a finding to close it: a park keeps `prior_status` and `prior_phase`.

## Should

Lowest-risk class first. Batch by class. Write the rule first where a lint can hold it. Ratchet what is not fixed. Deviate
with one line in `notes`.

## Enforcement

`/align-gate <N>` runs the matrix: `~/.claude/scripts/validate-align-artifacts.sh` (ledger, commits, all 34 AL rows) and
`align-sweep-gate.py` (line scope, re-detect zero, one way per pattern, test lock, names, ratchet). Mechanical run, boot and
zero-diff evidence are labelled `(agent-side)`.
