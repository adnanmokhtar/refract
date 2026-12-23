# Proof oracles: learning, facts and references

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
- **Regenerate twice** (V493, V496): regenerate in a scratch copy, then run the generator again and
  `cmp` the two outputs. Anchors: `bash ~/.claude/scripts/apply-anchors.sh "$COPY" --apply`. It
  re-anchors the five profile facets when `codebase-profile.md` changed, rewrites the legacy header
  and reports a corrupt marker set without touching it. Index, cheatsheet and digest:
  `@knowledge-curator` § 8. A second run that changes a byte is a non-idempotent generator: the
  variant fails.
- **Lockfile truth** (V494, V495, V506): the ledger's `truth` lines from `knowledge-facts.py`, read
  from the lockfile on disk (pnpm 9, npm 7+, yarn, poetry, uv, go.mod, Gemfile.lock,
  composer.lock). No lockfile → `UNREAD`, never consistent.

## Class variants

### V490. Re-resolve a path or cross-reference (`knowledge-ref-scan` §1, §4, §5)

- **Re-resolve a path or xref**: the path or pattern or ADR id resolves; a framework-only path is gone from the installed artifact
- the change: `git mv` rename, directory move, delete, case-only rename (fails on macOS through `test -e`, so resolve through `git ls-files`)
- the reference: a markdown link, an inline backtick, a fence token, a reference-style definition, an HTML `href`, an `@import`
- the path: relative `../`, root-relative, bare `x/`, an alias `@/lib/x` (live and dead), `path#anchor`, `path:12`, `path:12-20`
- the xref: `ai/patterns/x.md` cited but never installed; `ADR-0042` in a live anchor (a row) and in a pack-generic body (no row); `scripts/apply-anchors.sh` in an installed artifact where the project has no such file (a row) and where it has one (no row)
- pass: `--only` quiet on every site `--expand` listed; an abbreviation that resolves by unique suffix, a gitignored output, a placeholder and a history file stay quiet (precedents § 1, § 3, § 4, § 6)

### V491. Symbol with successor (`knowledge-ref-scan` §2)

- a deleted function; a renamed function (the successor is named); a function moved to another file (no row); `Class.method`; a symbol that survives only in a comment (a row, § 12)
- pass: the repointed name resolves in tracked non-doc source, or the line is gone (an external symbol never in history is the control, § 5)

### V492. Command resolves and runs (`knowledge-ref-scan` §3)

- **Proof**: the package script, make or just target, slash command, skill or agent resolves in a command set, and the documented invocation exits 0 in a scratch copy (or is a dry run the tool supports)
- a package script renamed; a script present in one workspace manifest and not another; a slash command uninstalled; a skill renamed
- pass: the command resolves in the project, global or plugin set and the invocation runs in a scratch copy (a global command, a `/api` route segment and `pnpm install` are the controls, § 23, § 33)

### V493. Marker and generator repair (`knowledge-ref-scan` §5, §6)

- a doubled start marker; a start without an end; an end without a start; six live blocks in one file; the generator's framework path in every anchor header
- pass: after `apply-anchors.sh --apply` one live pair per file and no framework path in the header; a second run prints no REPAIR, RELEV, REANCHOR or HEADER row and `cmp` finds no byte changed (a marker inside a fenced example is the control)

### V494. Typed fact (`knowledge-fact-scan` §1, §4)

- **Proof**: the typed-fact diff for the site is empty against the lockfile; across loaded files one value remains per key
- the lockfile resolves `@mikro-orm/postgresql` and an anchor says MySQL (a row); a `uuidv7` dependency and "ULID PKs" (a row); "React 18" with 19 locked (a row); Node 20 in `CLAUDE.md` and 22 in `AGENTS.md` (a row)
- pass: `--only` quiet on every site and one value per key across loaded files (`engines.node >=18` with "Node 22", a multi-engine capability line in a generic body, a disabled `mysql` MCP stub, env-named ports and "was MySQL, now Postgres" are the controls, § 9, § 10, § 14)

### V495. Count recomputed (`knowledge-fact-scan` §2)

- "every file 0001–0033 has a row" with 0001–0040 on disk; "12 modules" with 14 member directories; a stale artifact-count table
- pass: the count equals the tree's ("about 30 modules", "as of <date>" and a count whose set is not named are the controls, § 28)

### V496. Derived file regenerated (`knowledge-fact-scan` §5, §7)

- **Proof**: the index, cheatsheet, digest or anchor set regenerated from its source twice is byte-identical; N copies close with one regeneration
- an ADR added and the index not regenerated; a convention changed and the cheatsheet not regenerated; the profile corrected and the anchors not regenerated (177 copies, one finding); a digest naming a removed phase
- pass: the regenerate-twice harness, then the engine quiet on every site (an mtime bump with no content change is the control, § 13)

### V497. Citation window (`knowledge-fact-scan` §6)

- the cited line deleted; the cited line rewritten to a different fact; the cited file shortened past the line
- pass: the window carries the claim (a 2-line shift with the same text is the control; an aggregate claim stays Unconfirmed, § 27)

### V498. Module map (`knowledge-fact-scan` §3)

- a deleted module still listed; a module with ≥ 5 tracked files unlisted
- pass: the map names every such directory (a summary row `features/*` and a directory under 5 files are the controls)
