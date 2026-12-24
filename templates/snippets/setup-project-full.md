---
purpose: The rare cases of /setup-project — running it on another repo, how each study row is settled, the ledger of refused and kept files, a retired migration pack, what loads when in the finished setup, and what a drop-in tool setup means. commands/setup-project.md holds an ordinary run and names the section to open here.
---

# /setup-project: the rare cases

Read only the section [`setup-project.md`](../../commands/setup-project.md) named.

## Another repo

Every script takes the target as its first argument and none reads the current folder, so a run can be driven from anywhere.

1. Name `$TARGET_REPO` in every call, as an absolute path. Empty or relative, it points at the folder you happen to be in, which may be
   the Refract checkout itself.
2. After each step, `git status --porcelain` in the Refract checkout shows nothing new. If it does, a path went to the wrong
   root: stop.
3. The target's working tree is clean before the run; its git is the way back.
4. The mode comes from the target's contents, not from where you stand.

To repeat one part of the preflight alone: `detect-tracks.sh`, `study-existing.sh`, `deep-codebase-scan.sh [--refresh-mechanical]`,
`refresh-extract-checklist.sh`, each with `"$TARGET_REPO"`.

## Study rows

`apply-study-decisions.sh` settles each row of `_study-existing-report.md`:

| Row | What happens |
|---|---|
| `ADD` | The pack file is copied |
| `MERGE` | `merge-decide.py` merges three ways against the exact version it was installed from. No such version: DEFER, a person or you decide |
| `IDENTICAL-NO-OP` | Nothing |
| `REPLACE-OR-ENHANCE`, `ADOPT-PACK-TRIM`, `KEEP-OURS-*` | Only in old reports |

A line that never appeared in Refract's history is the team's and is kept byte for byte. Every write is backed up, read again and
rolled back if such a line went missing. What was decided and why: `.claude/_merge-decisions.md`.

```bash
~/.claude/scripts/apply-study-decisions.sh "$TARGET_REPO"                          # the table, writes nothing
~/.claude/scripts/apply-study-decisions.sh "$TARGET_REPO" --apply --conservative   # adds files, only lists the merges
~/.claude/scripts/merge-decide.py "$TARGET_REPO" --json="$TMPDIR/rows.json"        # one record per row
```

For a DEFERRED row: read both files, take what is new in the pack into the team's file by hand, then record it with `--resolve`.

## The ledger

`.claude/_refresh-decisions.md`. Each row that needs action ends APPLIED or recorded here; the audit studies again and refuses a
row that is neither (C2k).

```bash
apply-study-decisions.sh <target> --reject='pack/kind/file.md:why'      # wrong for this project; stays refused
apply-study-decisions.sh <target> --keep-ours='pack/kind/file.md:why'   # ours is better than today's pack file
apply-study-decisions.sh <target> --resolve='pack/kind/file.md:note'    # merged by hand
apply-study-decisions.sh <target> --keep='kind/file.md:why'             # a file only this project has
```

`KEEP-OURS` and `RESOLVED` open again when the pack file changes. `REJECTED` and `KEEP` stay until a person deletes the line.

**Refusing a command (M35 rule 4).** People type commands, so a refused one must not just vanish. When the project covers it under
another name, the reason says `→ use /<equivalent>`, and a small command with the refused name exists in `.claude/commands/` and
leads to the project's own skill or agent. Never copy the pack's version there. Agents, skills and rules do not need this.

## A finished migration

When `ai/migration/_v2-anchors.md` says `v1_status: reference`, or its `ledger_path` is gone, the study leaves the migration pack out and
prints `migration pack: retired`. Repeat that line in the report. `--include=migration` refreshes the pack anyway.

## Token efficiency

What the finished setup loads:

- **Every session**: `CLAUDE.md` (200 lines at most), `ai/_session-digest.md` (300 at most), and every `.claude/rules/` file without
  `paths:`. Claude Code loads those whether imported or not, so `wire-rule-imports.sh` reports their cost; it does not choose them.
- **By task**: `ai/_convention-cheatsheet.md` for code, `ai/business-domain.md` and `ai/business-flows.md` for a feature,
  `ai/_decision-index.md` for a design choice.
- **On demand**: the full conventions, patterns, decisions, runbooks and audits.

`_session-digest.md`, `_convention-cheatsheet.md` and `_decision-index.md` are REGENERATED, not hand-edited: the full files are the source.

## Drop-in replacement principle

Someone who closes Claude Code and opens another enabled tool finds the same commands, agents, skills, rules and hooks there, in that tool's
own format. This command writes the source; `/setup-project-adapters` translates it. `/setup-project`, `/refine-prompt` and
`/scaffold-project` themselves stay in Claude Code.

A file an older setup left at a path the tool no longer reads is written again at the new path and named in the report. Where each
tool reads from: [`_registry.md`](../tool-adapters/_registry.md).

`/setup-project-adapters` cannot be called by the Skill tool. This run reads its page and follows it, because the person already typed
the command it belongs to. A command a model may start on its own never does this: it prints the line for the person to type.
