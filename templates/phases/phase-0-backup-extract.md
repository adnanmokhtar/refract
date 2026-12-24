---
phase: 0
name: backup-extract
applies-to-modes: [REFRESH, REFINE, UPGRADE]   # sections 0.1-0.3 only; section 0.0 runs in every mode
inputs: [target-repo, prior-setup-version-marker]
outputs: [backup-tarball, .claude/_refresh-extract.md]
exit-criteria: a backup that is not empty exists; prior knowledge is written into .claude/_refresh-extract.md sections 2-12
---

# Phase 0: reports, backup, prior knowledge

Phase 1 runs before this one: 0.0 needs its mode.

## 0.0 Preflight (every mode, never skipped)

```bash
~/.claude/scripts/run-preflight.sh "$TARGET_REPO" --mode=$MODE
```

- Give it no pack list: a guess turns detection off and narrows every report. `--include=<keys>`, `--force` and `--dry-run` pass through.
- Exit codes: `phase-4.0-preflight.md` § Exit-code contract.

Read what it wrote in `.claude/`. The reports decide, not your memory of the repo:

| Report | Answers | You fill |
|---|---|---|
| `_pack-coverage-report.md` | Which pack files are missing here | nothing |
| `_study-existing-report.md` | What to do with each file that is in both | nothing |
| `_codebase-scan.md` | What the code looks like | sections 8 to 15; 15 holds at least 3 structural recommendations on a repo that is not trivial |
| `_refresh-extract.md` | What must be kept | sections 2 to 12, in 0.2; CREATE and ENHANCE: only 9, with a V1 to V2 layout |
| `_mcp-recommendations.md` | Which MCP servers the repo's evidence supports, and what was written | nothing. Name each row of its Unwired section to the person: nothing was configured for it |

**If any report has an actionable item, "no work to do" is forbidden.** Phase 5 compares the reports with what Phase 4 did.

It also prints the import graph's node count. 0 nodes in a repo with source files is a finding: report it.

CREATE and ENHANCE stop here and go to Phase 2.

## 0.1 Backup

The preflight already copied the whole setup to `.claude/backups/<YYYYMMDD-HHMMSS>/`, with `_backup-manifest.txt` and `restore.sh`.

1. Check that the folder exists and is not empty. Missing or empty: **HALT, write nothing.**
2. `--backup-dir=<path>`: `cp -R` that folder there. Its `restore.sh` works from any place.
3. `--no-backup`: warn that there is no way back, and go on only after the person says yes.
4. Never delete a backup. The person decides.

## 0.2 Extract prior knowledge

Fill the sections the script wrote in `.claude/_refresh-extract.md`. Replace each `<TBD>` in place. Do not renumber, add a section, start a second file or delete this one: the audit reads it by heading name, long after the run.

Read in this order. A file equal to its pack source is not extracted; write only the difference.

| Read | Into § | Keep |
|---|---|---|
| `ai/decisions/*.md`, `ai/audits/*.md`, `ai/failures/*.md` | 2 | All, word for word. They only grow, and are never made again |
| `ai/dynamic/feedback-learned.md`, `ai/dynamic/learnings.md`, an older setup's `ai/dynamic/corrections.md` | 3 | All, word for word: the person said "not like that" |
| `ai/business-domain.md`, `ai/project-goals.md`, `ai/users-and-personas.md`, the project blocks of `CLAUDE.md` and `AGENTS.md` | 4 | Goals, users, limits, anti-goals, terms, core flows |
| `ai/conventions.md`, `ai/_convention-cheatsheet.md`, `.claude/rules/*.md` | 5 | What is not generic; the difference from the pack rules |
| `.claude/agents/`, `.claude/skills/`, `.claude/commands/` | 6 | Files in no pack; the team's edits to pack files, and which generic one each replaces |
| `ai/patterns/`, `ai/runbooks/`, `ai/architecture.md`, `ai/runtime/*.md` | 7 | Patterns an ADR or CLAUDE.md names or that explain a why; steps and facts the code does not show. `ai/runtime/` word for word |
| `.claude/codebase-profile.md` | 8 | Stack and versions. Phase 2 checks them again |
| V1 and V2 folders, or `--include=migration` | 9 | The V1 to V2 mapping |
| `.claude/hooks/*.sh`, `.claude/git-hooks/post-*` | 10 | The difference from the baseline; 4.1 puts it back |
| Every other file in `ai/` and `.claude/` that someone touched | 11 | Word for word. Phase 4 restores it, or lists it in 12 |
| What you leave out on purpose | 12 | Path and one-line reason |

**In doubt, extract.** One extra row costs nothing; a dropped one is lost for good.

- The audit fails on an unfilled section 2 to 8, and 9 when it applies. Nothing checks 10 to 12 but you.
- More than 200 files: up to 4 parallel readers, one group of sections each; you write the file.
- Section 1 belongs to the script. Append one line at its end when you finish:

```
Extraction tally: <N> durable items from <M> files read; <P> marked regen-without-preservation (see § 12).
```

## 0.3 Preview, then wait (REFRESH and UPGRADE)

```
REFRESH MODE: preview before apply
  Backup:      <folder> (<files>, <size>); restore with <folder>/restore.sh
  Extracted:   <N> items: ADRs <n>, terms <n>, conventions <n>, custom rules <n>, corrections <n>
  Drop list:   <P> pack-equal files
  Merged:      .claude/{rules,agents,skills,commands}, ai/patterns/: new pack text in, your edits kept
  Rewritten:   ai/conventions.md, the compact files
  Kept:        every ADR, glossary, project intent, corrections, everything in no pack
Proceed with backup + regen? [y/n]
```

Wait for `y`, unless `--yes` or `--force-replace-all` is set. `--dry-run` prints this and ends.
