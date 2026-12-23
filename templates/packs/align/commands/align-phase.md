---
description: "Use to fix one phase of the align plan row by row, one commit per row, each proved before the next, with a summary at the end. /align-fast runs the same phase in parallel; /align-gate decides whether it may advance."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-phase <N>

For every row of phase N, in plan order, run `.claude/skills/find-and-align/SKILL.md` Steps 1 to 6. The skill is the whole contract of a row; this page is what surrounds it.

The written convention is already the decision. Do not ask whether it is right, offer options, or draft an ADR that makes a deviation legal. Three things are questions (`askPolicy`, [`ask-policy.md`](../../../snippets/ask-policy.md), says when): a fix that changes behaviour beyond its proof class, a wrapper that does not exist or cannot do what the site needs, and a heavy row whose impact reaches a consumer the plan missed.

| Flag | Effect |
|---|---|
| `--dry-run` | Steps 1 to 3 only, no edit |
| `--start-from=<id>` | go on from that row; the current commit becomes the ledger's `phase_base` when the oracle was changed in between |
| `--stop-on-halt` | stop at the first halt (default: go on, list them at the end) |
| `--heavy` | treat every row as heavy |
| `--max-parallel=<N>` | default 1; isolation as in `/align-fast` |
| `--reviewer=<name>`, `--review-timeout=<t>` | who approves heavy rows; when to remind |
| `--allow-main` | run on `main` or `master` (refused otherwise) |

## 1. Before the first row

Halt unless all hold: phase N is in `ai/align/plan.md` with rows at `planned` (or `detected`); `git status --porcelain` is empty; lint, types, build and tests are green at HEAD (`/check-health` first: a red start hides what a row broke); the branch is not `main`; the oracle map has a T1 or T2 row; `align-sweep-gate.py` is there. A missing `token-map.py` or browser is no halt: its step prints `NOT RUN`.

```bash
RUN=$(mktemp -d "${TMPDIR:-/tmp}/align-phase.XXXXXX"); export GIT_OPTIONAL_LOCKS=0
OM=$(find .claude/skills -path '*/convention-oracle/scripts/oracle-map.py' 2>/dev/null | head -1)
python3 -I "$OM" . --out="$RUN/oracle" > "$RUN/oracle.log" 2>&1; echo "oracle-map exit $?"
PHASE_BASE=$(git rev-parse HEAD); echo "phase base $PHASE_BASE"
```

## 2. Each row

- `@align-idiom-auditor` reads the plan of the row before the edit and the commit after it.
- One row, one commit: `align/<phase-N>/<row-id>: <description>`, the ledger update in it, the evidence, the oracle line and the verb in the body.
- **A failed step** reverts the row: `status: halted`, `ai/align/halts/<row-id>.md` with the step, its line and where it goes. Then the next row.
- **A heavy row** (more than 10 files, a package boundary or public API, a permission, tenant or auth gate, a VC row on a shared component) gets `ai/align/impact/<id>.md`, its own PR, and waits at `pending-review`. The rest go on, in one PR.
- **A missing idiom** is never built here: the oracle does not change inside a phase. Park the row, close the phase, build and declare it in its own commit ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 10), `/align-unpark` it, then `--start-from=<id>` on a new base.
- A commit hook that changes files is part of the fix: verify again. A fix that needs another repo halts to `/cross-repo-task` when that command is installed.
- Never bundle rows, skip a ladder step, count `NOT RUN` as PASS, write `approval:`, or edit a test, snapshot, fixture, lint config, baseline or oracle file.

## 3. After the last row

One value replaced in two ways by two rows shows only here:

```bash
G=$(find .claude/skills -path '*/find-and-align/scripts/align-sweep-gate.py' 2>/dev/null | head -1)
for c in consistency scope lock-paths names ratchet; do
  TMPDIR="$RUN" python3 -I "$G" "$c" --repo=. --base="$PHASE_BASE" --ledger=ai/align/ledger.md --json > "$RUN/phase-$c.json"
  echo "phase $c exit $? (0 PASS · 1 FAIL · 4 NOT RUN)"; done
```

A FAIL halts the rows it names.

## 4. Print

```
Phase <N>, <theme>: <n> rows
  Fixed <F> (EQ <E>, of them static <s>; FN <Fn>; VC approved <V>) · Routed <R> (<command> × k) · Pending approval <A>
  Pending ratification <G> · Pending review <P> · Aged out <O> · Halted <H>
Lines: +<added> / -<removed>; structural net <net>, must be ≤ 0
Phase sweep: consistency <r> · scope <r> · lock-paths <r> · names <r> · ratchet <r>
Lint, types, build <r> · tests <r>, count <base> → <head> · coverage <pre>% → <post>%
Halts: <id>: <step>, <reason> → <where>
Next: /align-gate <N> · /align-park <id> "<reason>" · /align-rollback <N>
```
