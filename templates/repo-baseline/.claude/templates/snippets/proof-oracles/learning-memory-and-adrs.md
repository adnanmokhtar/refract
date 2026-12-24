# Proof oracles: learning, memory, decisions and load budget

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **S** is a fact with both ends (the knowledge line and the truth beside it), **T** the engine's exit on that site (`--only=<file>:<line>` prints the row before the edit, nothing after), **U** a derived file generated twice, byte-identical (`cmp`).

- **The source wins**: lockfile, `git ls-files`, the cited line at HEAD, the ADR. Never edit the source to match a claim. An Accepted ADR whose chosen option is not in the code goes to the user.
- Freshness is content or commits, never a file's mtime.
- N copies of one stale line are fixed at the generator and count as one finding. A derived file is never edited by hand.
- Records are kept: mark `RESOLVED → <sha>`, `SUPERSEDED` or `PROMOTED → ADR-NNNN`, never delete.
- Engine exit 2, no git, or a fact with no lockfile (`UNREAD`): `blocked`. Quiet before the edit: `not reproduced`, no edit.

Settled questions: [`../precedents/learning.md`](../precedents/learning.md).

## Harnesses

- **Re-run one site** (every S and T variant):
  `python3 -I .claude/skills/<skill>/scripts/<engine>.py . --only=<file>:<line>`. It exits 1 with
  the row while the site fails, 0 once it is quiet, 2 when a lane is blocked. The engines are
  `knowledge-refs.py`, `knowledge-facts.py`, `sink-audit.py` and `adr-index.py`. `load-budget.py`
  re-measures the whole repo with `--classes=<n>`. Every engine's `--self-test` covers each class's
  seed and decoy. `--expand` lists every site of a grouped row, and that list is the whole-class
  check after a fix.
- **Lockfile truth** (V494, V495, V506): the ledger's `truth` lines from `knowledge-facts.py`, read
  from the lockfile on disk (pnpm 9, npm 7+, yarn, poetry, uv, go.mod, Gemfile.lock,
  composer.lock). No lockfile → `UNREAD`, never consistent.
- **Reconcile on write** (V500, V501): `sink-audit.py . --entry=<sink>:<line>` checks a new entry
  against every other entry (duplicate, contradiction) and its own provenance before
  `/learn-from-task` appends it.
- **Eval coverage** (V502): `sink-audit.py . --eval-coverage` prints cases, guards, units and the
  unguarded list as JSON; `/eval --coverage` grades from it.
- **ADR table** (V504, V505): `adr-index.py . --list` prints id, file, status, superseded-by and
  supersedes, before and after the fix.
- **Loader** (V507, V508): `load-budget.py .` with the budgets it prints (CLAUDE.md 200 effective
  lines and 4 import hops, from the memory docs; rule tokens 12,000 from `audit-setup.sh` C2u;
  MEMORY.md 200 lines or 25,600 bytes, only with `--memory-dir`). In a live session, `/memory`
  lists what loaded.

## Class variants

### V499. Sink entry re-resolves (`memory-hygiene-scan` §1)

- **Proof**: the open entry's citations resolve (path tracked, line ≤ EOF, symbol within ±3), or the entry carries a terminal state and a reason
- an entry citing a deleted path; an entry citing line 205 of a 120-line file; a learning citing a removed rule
- pass: the entry re-resolves, or carries `RESOLVED → <sha>` or `SUPERSEDED` with a reason (a RESOLVED entry citing a deleted path and a preference entry are the controls, § 19)

### V500. Duplicate merged, contradiction resolved (`memory-hygiene-scan` §2, §3)

- the same correction recorded twice; the same failure twice; two learnings with opposite rules on one subject; a feedback entry contradicting `CLAUDE.md`
- pass: one entry with both citations; the contradiction resolved by the newer explicit statement and the other marked, both quotes in the run ledger (an index line plus its topic file and a superseded pair are the controls, § 18, § 14)

### V501. Provenance and lifecycle (`memory-hygiene-scan` §4, §5, §6)

- an undated entry; an entry with no `Where` or `Source`; a READY pattern past its threshold, unpromoted; a `Repeated: 3` feedback unpromoted; "never use transactions" from one incident
- pass: date, source and citation present; the entry promoted or its state recorded with a reason; the universal lesson narrowed or given a second case (a "user, <date>" entry and a one-incident safety lesson are the controls, § 19, § 20)

### V502. Lesson becomes enforcement (`memory-hygiene-scan` §7, §9; `/eval --coverage`)

- "never import axios directly" with no lint rule; "run migrations with lock_timeout" with no check; a promoted rule with no eval case; a case with no MUST assertion
- pass: the new lint rule, hook or test fails on a violating snippet before it is wired and passes on the fixed one; the eval case's MUST fails on a violating answer (a judgment rule and a convention routed to align are the controls)

### V503. Consumer reads the format (`memory-hygiene-scan` §8)

- the drift log redefined and `session-start.sh` greps `^Severity:`; learned patterns written without `Status:`; the curator's `status OPEN` against a sink with no Status field
- pass: the ratio is ≥ 0.5, or the consumer reads the declared `## Format per entry` (a sink declaring its own format, read correctly, is the control, § 24)

### V504. ADR reciprocity (`decision-record-scan` §1, §2)

- a supersede with no back link; a Superseded status naming no successor; a status that is not a lifecycle word
- pass: both links present and `--list` shows the pair (a partial supersede marked `Amended by` and a correct reciprocal pair are the controls, § 29)

### V505. ADR home and citations (`decision-record-scan` §0, §3)

- ADRs in `docs/decisions` while `/promote-decision` writes and health check 2 reads `ai/decisions`; a superseded ADR cited as current in `CLAUDE.md`
- pass: every consumer reads the home `adr-index.py --list` resolves; the citation repointed (a history-marked citation and a dated file name are the controls, § 14, § 30)

### V506. Chosen option present (`decision-record-scan` §4)

- an Accepted "Express" ADR with only Fastify in manifests; a chosen package removed in an upgrade
- pass: the chosen package is present, or the user has written a superseding ADR (a rejected option in "Considered options" is the control, § 2)

### V507. Load budget (`context-load-scan` §1)

- **Proof**: effective `CLAUDE.md` lines, the import closure, always-on rule tokens, MEMORY.md head and per-tool limits are under their sourced budgets, re-measured after the change
- `CLAUDE.md` at 205 effective lines; always-on rules over the token budget; a `globs:`-only rule counted as path-scoped; MEMORY.md at 26 KB; a Copilot file past 4,000 characters
- pass: re-measured under every budget after the move (a 260-line `CLAUDE.md` whose 80 lines are an HTML block comment and `paths:`-scoped rules are the controls, § 21, § 22)

### V508. `AGENTS.md` loads (`context-load-scan` §2)

- **Proof**: `CLAUDE.md` imports `@AGENTS.md`, or one is a symlink to the other; `/memory` lists the file in a session
- `AGENTS.md` beside `CLAUDE.md` with no import and no symlink
- pass: `@AGENTS.md` in `CLAUDE.md`, or a symlink; the row stays Unconfirmed when the user setting may load it (a symlinked pair is the control, § 16)

### V509. Oracle at HEAD (`context-load-scan` §4)

- the census sha behind HEAD with commits touching cited paths; the oracle absent in a member that has a profile
- pass: after `/refresh-knowledge` the census sha equals HEAD and the approval stamp is byte-identical to before (a repo with no commit since the census is the control)
