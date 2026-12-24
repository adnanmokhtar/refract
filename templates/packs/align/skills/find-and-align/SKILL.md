---
name: find-and-align
description: "Closes one align ledger row: sends rows other packs own to their fix command, re-checks the row, edits only the matched code, then proves it with the sweep gate and a zero style difference or a named approval. Used by the align fix commands."
kind: skill
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: find-and-align

A row is closed when its convention holds at **every** evidence line, nothing else changed, and the proof of its class passed. A green build is not that proof.

One row, one commit: `align/<phase-N>/<id>: <description>`. `--dry-run` stops after Step 3.

**Inputs:** the row in `ai/align/ledger.md` (`al_class`, `oracle`, `oracle_tier`, `owner`, `evidence`, `scope`, `closure_verb`, `shared_equivalent` or `idiom_cited`, `proof_class`, `detector_cmd` or `detector_re`, `detector_scope`, `canary`, `approval`, `tier`), a run folder `$RUN` outside the repo, the commit before the first edit as `BASE`, and `$RUN/oracle` (`convention-oracle` group 0).

## Step 1: ROUTE

Not align's to close: set `routed (<command>)` with the audit id, no commit.

| The row is | Goes to |
|---|---|
| injection, secret, auth gate, tenant filter, validation | `/security-fix` |
| N+1, index, cache, sequential await | `/perf-fix`, `/db-fix`. Pack absent and the oracle names the idiom: stay here, with a baseline **measured** by a failing test, never a number in `notes` |
| silent catch, dead code, a copy that differs, complexity | `/quality-fix` |
| new copy, a catalog defect, a11y on a native element | `/frontend-fix` |
| an error shape against a declared contract | `/backend-fix`; none declared → `/polish` |
| casing, pagination, a token or state that does not exist | `/polish` |
| the wrapper cannot do what the site needs | `/unify-surfaces` |
| layer rework beyond a named public entry | `/optimize` |
| a rename of a wire, database, env or generated name | `/refactor` with an ADR |
| a T2g oracle | `pending-ratification`: "confirm `<doc:line>`", never an edit |
| an idiom no oracle names | halt `missing-idiom` (`decide-before-change.md` § 10) |

## Step 2: DETECT

Re-run `detector_cmd` on the evidence files. Still there: go on. Moved in the file: update the evidence. Gone, and the search did match files: `archived-pre-existing`, no commit. Matched 0 files: halt `re-detect-vacuous`. Then check the quote still stands in its file; if not, halt `oracle-gone`.

## Step 3: DECIDE

| Swap | **EQ** when | Else |
|---|---|---|
| literal → token | equal to the token's value in **every** theme, one property family, exactly one semantic candidate: `token-map.py <root> --lookup=<value> --prop=<css prop> --site=<file>` prints `EXACT … eq=yes` | AL-06, **VC** |
| raw → wrapper | the wrapper's defaults repeat the raw call's options, shown in a table | **VC**, or a wrapper gap |
| copy → key | the literal equals an existing value in the right namespace, in every locale | `/frontend-fix` |
| rename | not exported, or every user is in the repo; no serialised name | `/refactor` + ADR |
| add a declared gate or idiom | | **FN**, proved by a behaviour test (V401) |

Without `token-map.py` the row stays VC and L8 is NOT RUN.

Then `@align-idiom-auditor` reads the plan. HALT: no edit.

## Step 4: FIX

- **Change only the matched expression**, plus one import added and one removed. A `rename` also touches the references the language server lists; a `dedupe` deletes the copy.
- **The verb** is one of the 21 in `align-discipline-full.md`. Structural: net lines ≤ 0. Functional: the block calls the idiom it cites. No symbol the oracle does not name.
- **Tests, snapshots, fixtures, the class's lint config and baselines are read-only.** A swap that "needs" a new snapshot was not equal: revert, make it VC.
- **Many equal sites:** write a lint or ast-grep rule with good and bad cases, try it from `$RUN` on a few files, read every diff, then sweep.
- Only files in `scope`.

## Step 5: VERIFY

Stop at the first FAIL and revert.

```bash
G=$(find .claude/skills -path '*/find-and-align/scripts/align-sweep-gate.py' 2>/dev/null | head -1)
TM=$(find .claude/skills -name token-map.py -path '*design-token-audit*' 2>/dev/null | head -1)
GIT_OPTIONAL_LOCKS=0 TMPDIR="$RUN" python3 -I "$G" ladder --repo=. --base="$BASE" --ledger=ai/align/ledger.md \
  --oracle="$RUN/oracle" ${TM:+--tokens="$TM"} --run-json="$RUN/run.json" --json > "$RUN/ladder-$ID.json"; echo "exit $?"
# 0 PASS or PASS-flagged · 1 FAIL · 2 usage · 4 NOT RUN or pending-review.  --all runs every step.
```

| Step | Fails when | By | V |
|---|---|---|---|
| L0 `oracle` | the quote or rule id is not in base | script | V389 |
| L1 `approval` | a VC row has no `approval: <name>@<iso>` → `pending-approval` | script | V407 |
| L2 | the new rule misses a bad case or flags a good one | you | |
| L3 `diffkind`, `lock-paths` | a file changed only in space or comments; a test, snapshot, fixture, lint config, baseline or oracle file changed | script | V392, V408 |
| L4 `scope` | a removed line is neither evidence nor footprint; an evidence line is unchanged; a file outside `scope` (AL-34) | script | V392 |
| L5 `redetect` | a hit left at the evidence, or a new one in touched files | script | V391 |
| L6 `consistency` | one before-value got two after-values (AL-33), unless they differ by role | script | V393 |
| L7 `names` | a token, import or export that does not exist | script | V398 |
| L8 `roundtrip` | an EQ token differs in a theme → AL-06 | script | V397 |
| L9 | rule at error, lint, types, build or scoped tests red | you | V402, V404 |
| L10a (EQ) | any computed style differs, per route and theme, base against head on one machine; no browser: compiled CSS differs | you | V394, V396 |
| L10b (VC) | the visual diff (`maxDiffPixels: 0`, baseline from before the change) is not approved | you | V407 |
| L11 `ratchet` | a baseline grew, a suppression was added, a rule loosened | script | V395 |
| L12 `lock-count` | fewer test cases or assertions, coverage down over 5 points, full suite or `smoke-verify` red | script, you | V408 |
| L13 `vacuous` | a rule matched 0 files or missed the canary → NOT RUN | script | V399 |

Tools write nothing: `tsc --noEmit --incremental false`, no `--cache`, Ruff `--no-cache`. A judge (`--judge`) may turn PASS into `pending-review`, never FAIL into PASS.

**Never auto-accept a visual diff, and never fill `approval:` yourself.** With neither a browser nor compiled CSS, an EQ row that passes L8 is `[report-with-fix] (static EQ)`.

**Extra proof by verb:** wrapper swap, a render test of the site; `dedupe`, a test of both copies on this site's inputs, then no orphan left (V403); move, the boundary tool green on every module (V404); `add-gate`, a render as the role that must not see it, failing first (V401); a rule turned on, its baseline made **after** the fixes.

Then `@align-idiom-auditor` reads the commit. HALT: revert, never amend.

## Step 6: RECORD

- `fixed`: `fixed_at`, `commit`, `gaps_closed` = the number of evidence lines, `proof_class`, `proof` (V-numbers and the ladder file), `approval` for VC. A heavy row waits at `pending-review` for a named reviewer; never approve it yourself or lower its tier.
- `routed`, `pending-approval`, `pending-ratification`: no commit; write the question into the row.
- `halted`: `halt_reason`, and `ai/align/halts/<id>.md` with the failing step and where it goes. Seven of eight places closed is `halted`.
- `archived-pre-existing`: only Step 2, never for a false positive.

List each NOT RUN step with its reason; the row is never `verified` on it. A flaky test: one retry, then name it.

Print one line per step (`L5 redetect PASS '<before>' 1 → 0`), then `verdict PASS: fixed in <commit subject> (<sha>)`.
