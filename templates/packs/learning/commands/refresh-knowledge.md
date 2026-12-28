---
description: "Makes the AI's knowledge files true again: reads the code anew after a large change and updates profile, conventions and ai/, or closes the findings of /audit-knowledge (--from-audit). Not when the stack itself changed (/setup-project --refresh)."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refresh-knowledge [--dry-run] [--from-audit=<report> | <finding-id> … | --all]

| Mode | Use it | It writes |
|---|---|---|
| default | the code moved: a large refactor, a new framework, database or id scheme; or the audit says the profile is old | the extracted profile, `.claude/codebase-profile.md`, `ai/`, dead names on facts pages, and the anchor blocks through `apply-anchors.sh` |
| `--from-audit` | `/audit-knowledge` found faults | only the knowledge files named by its findings, a run ledger, a fix report |

Not in the middle of a feature, not right after `/setup-project`.

## Rules for both modes

- **The code is the truth.** Source says X and the knowledge says Y: write X, without asking. One exception: an accepted decision the code no longer follows is the user's to settle.
- **Never edit a derived file.** Anchor blocks, `_session-digest.md`, `_decision-index.md` and `_convention-cheatsheet.md` are regenerated from their source, twice; the second run changes no byte. A line someone wrote only in the derived file goes into the source first (`@knowledge-curator` § 8).
- **Never delete a record.** An entry becomes `RESOLVED → <sha>` or `SUPERSEDED` with a reason; duplicates merge with both citations; a decision is superseded or amended.
- Never change code, a manifest, a lockfile or a test to make a knowledge line true.
- Clean tree first (`git status --porcelain` is empty), else stop: commit, or use a new worktree. Never `git stash`.
- A marker missing or moved, or `apply-anchors.sh` prints `MARKER-CORRUPT`: stop, and the user places it.

## Default: read the code again

1. **Baseline.** `git rev-parse HEAD`. No `.claude/codebase-profile.md` or `ai/conventions.md`: that is `/setup-project`.
2. **Extract; do not walk by hand.** Work out `repo_shape`, `shape_signal` and `members` from disk, not from the old profile. Invoke `extract-codebase-overview` with them; it rewrites `.claude/_extracted-codebase.md` and calls `extract-business-context`. Then `extract-base-class-idiom` for each base class with three or more dependents. Copy the old `approved_by:` and `approved_hash:` lines unchanged: the hash no longer matches, which is how a person learns to read it again.
3. **Compare.** Write `.claude/codebase-profile.md.new` from the new extraction, then diff it with the old profile, and the new extraction with `git show HEAD:.claude/_extracted-codebase.md`. Read `ai/conventions.md`, `ai/modules.md`, `ai/stack.md` and `ai/business-domain.md` only now. Sort every change: `ADDED`, `CHANGED` (a changed profile line makes every anchor quoting it stale), `REMOVED` (repoint or delete each reference). A category newly `[CONTESTED]` is never a new rule: both options with counts go to `ai/conventions.md` § Unsettled conventions and `ai/dynamic/decisions-pending.md`.
4. **Show the sorted list and ask once.** `--dry-run` ends here. An entry with no clear winner stops the run: print both sides with their commits. "Keep the old text" is not a choice; the user can move it below the marker, where it is theirs.
5. **Write.** Replace the profile and remove the `.new` file. `bash ~/.claude/scripts/apply-anchors.sh . --apply`, twice: the second prints `Long blocks shortened: 0` and `Profile pointers refreshed: 0`. Update `ai/conventions.md` above the marker only, the changed rows of `ai/modules.md` and `ai/stack.md`, `ai/dynamic/changelog.md`, and `ai/status.md` § Recent Changes. `.claude/skills/*-facts/SKILL.md`: `extract-field-facts` § Later (each name still exists; nothing a person wrote is rewritten). `@pattern-emergence-watcher` over what was added or changed. `@knowledge-curator` mode `regenerate`.
6. **Check.** The extraction names the commit of step 1; `approved_by:` is unchanged; `knowledge-facts.py . --classes=1,4,5,6` prints nothing for what changed; user text below the markers is intact; one added and one changed item are opened in the real files. Then run `/audit-knowledge`.

## `--from-audit`: one finding at a time

Input: the named report, or the latest `ai/audits/<date>-knowledge.md`, and its `## What to do next`; finding ids from it; or one finding the user states with its `file:line`. None: stop and send to `/audit-knowledge`; never make up a list. High first, and within a level the cause with most places first. Findings routed to another pack are not touched.

1. **See it fail.** The engine that found it, on that line:
   ```bash
   KS="${KS:-.claude/skills}"; [ -f "$KS/knowledge-ref-scan/scripts/kn_common.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
   python3 -I "$KS/knowledge-ref-scan/scripts/knowledge-refs.py" . --only=<file>:<line>; echo "exit $?"   # 1 fires, 0 quiet, 2 blocked
   ```
   The others: `knowledge-fact-scan/scripts/knowledge-facts.py`, `memory-hygiene-scan/scripts/sink-audit.py`, `decision-record-scan/scripts/adr-index.py`; `context-load-scan/scripts/load-budget.py` takes `--classes=<n>` instead of `--only`. A finding no engine has (a reader found it, or it is on a facts page) is re-read at both ends. Quiet: `not reproduced`, no edit. An unconfirmed one is settled first.
2. **Fix it at the source**, by the table in [`refresh-knowledge-full.md`](../../../snippets/refresh-knowledge-full.md) § 1. Allowed: `CLAUDE.md`, `CLAUDE.local.md`, `AGENTS.md`, `ai/**` except history, the profile, facts pages, the project's own rules, and anchor blocks through the generator. Anything else: stop and route.
3. **See it quiet**: on the line, on every place `--expand` lists for the same cause, and no new row in that class. The new text's own names and facts must hold too.
4. **Derived files**: regenerate twice and compare bytes.
5. **Write the ledger row** in `ai/runs/<date>-knowledge-fix-<4hex>/ledger.md`:
   `| Finding | Class | Probe before | Remedy | Probe after | Root cause (--expand) | Twice | State |`

Not closed: no failing check before, a place left over, or a second regeneration that changed a byte. Found = fixed + explained + follow-up.

**Ask first** (as `askPolicy` says, [`ask-policy.md`](../../../snippets/ask-policy.md)): deleting an instruction whose target has no successor; a contradiction no explicit user statement settles; a decision's status beyond the missing back link; promoting an entry; moving text out of a `CLAUDE.md` section the user wrote.

## Report

Default: the sorted changes, the re-anchor counts, the engine check. `--from-audit`: `ai/audits/<YYYY-MM-DD>-knowledge-fix.md` with the ledger, `Re-audit: <was> → <now>`, `Status: COMPLETE | INCOMPLETE`, and a line in `ai/dynamic/changelog.md`.

End with `## What to do next`: one numbered list, MUST FIX, SHOULD FIX, OPTIONAL, each with `file:line`, fix and the check; a stopped item names the decision the user owes. All closed: one line. Extraction keeps reading vendored or generated code: list it in `.claude/refresh-ignore.txt`.
