---
name: apply-pack-adaptation
description: "Fits files a pack installed to this project: reads each, takes one logged decision (add a project block, point to the project's page, delete, deepen), writes only between markers with a hash check. For /setup-project Phases 4.6 to 4.8."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# apply-pack-adaptation

Project facts live once, in `ai/conventions.md`, the cheatsheet, `.claude/codebase-profile.md` and the `.claude/skills/<field>-facts/SKILL.md` pages (`extract-field-facts`); a block points there and never copies them. `apply-anchors.sh` gives a block to each file whose subject is in this code. By hand, take only the files Rule 7 names (`templates/rule-7-phase-4-6-file-adaptation.md`, step 2): a `<TBD: …>` left, advice this project contradicts or that failed here, a fuller file of the project's own, no use here. For each: STUDY it, DECIDE one row, ACT, log it. The rest stay as shipped.

- Every name and path written into a block is found in the extraction: `_extracted-codebase.md` or `_extracted-idioms.md` in round one, `_refine-extract.md` in round two. One that is not came from another project or was made up: study the file again, and if it is still there, stop the run and list it (Phase 5.3.5 checks the same).
- No `etc.`, "roughly", `the project's <X>`, "your service layer". No signal for a topic: `<NOT-DETECTED: <reason>>`, never an invented one.

| Mode | Phase | Works on | Read next |
|---|---|---|---|
| CREATE, ENHANCE-retrofit, ENHANCE-extend, REFRESH | 4.6 | files just copied from packs | this page |
| REFINE | 4.6-DEEP, and 4.7-DEEP for `ai/*.md` | files that score under 70 in `compute-anchor-density` | `references/refine-and-adapters.md` |
| ADAPTER-SYNC | 4.8-DEEP | other tools' files (`.cursor/`, `AGENTS.md`, …) made from the files just deepened | the same reference |

## Inputs

- `pack_added_files`, `project_name`, `mode`. REFINE: `refine_extract_path` (missing or empty: stop). REFINE and ADAPTER-SYNC: `max_subagents` (default 8; one writer per file). ADAPTER-SYNC: `adapters`, `index_refresh` (true when the affected list holds a NEW-FILE).
- Always read: `.claude/_extracted-codebase.md`, `.claude/_extracted-idioms.md`, `.claude/_extracted-business.md`, `.claude/codebase-profile.md`, `ai/conventions.md`, `ai/business-domain.md`. When present: `ai/_decision-index.md`, `ai/failures/_index.md`.

## 1. STUDY

Look for the file's topic in the extraction; in `ai/failures/_index.md` (was the pack's advice tried here, and did it fail?); in `ai/patterns/*.md` and `.claude/rules/*.md` (does the project already have a fuller file of its own?).

## 2. DECIDE (round one): exactly one

| Decision | When | Do |
|---|---|---|
| `CHANGE-anchor` | the topic matters here and the body is right | add the project block |
| `CHANGE-anchor-with-warn` | the topic matters and the body disagrees with this project | the block also says **Conflicts with generic body**: the line quoted, what this project does, the ADR or failure entry |
| `LEAVE-with-redirect` | the project has its own fuller file | put the note below on top |
| `LEAVE-delete` | the topic does not exist here (GitOps rules, no GitOps) | delete this pack-added file and log why |

```markdown
> **This project's primary guidance is `<project-file>`** (<NN> lines, project-authored).
> The generic content below is background only.
```

| Mode | Lines | Built from |
|---|---|---|
| CREATE | 5 to 10 | the prompt and the planned structure; unknowns are `_TBD: fill in when code exists_` |
| ENHANCE-retrofit | 20 to 40 | real bases, dependent counts, paths, conventions, domain facts |
| ENHANCE-extend | 20 to 40 | the same, plus links to the project's own files; lean to redirect |
| REFRESH | 20 to 40 | the same, plus ADR reasons and past failures |

## 3. ACT

Block shapes: **`references/anchor-block-shapes.md`**. The markers sit at column 0, outside a code fence. The body under the block does not change.

- `[EXTRACTION-WEAK]`: there is no signal. Write 5 to 10 lines from what is known (stack, paths, file naming) and put `[EXTRACTION-WEAK]` in the block.
- `[SAMPLED: <seen>/<present> <unit>]`: there is signal, from part of the code. Write the block at full length. A line that speaks for more than the files read is written `[inferred: <basis>; sampled <seen>/<present> <unit>]`, never as found. A line about the cited file itself stays found.
- **`<TBD: …>` placeholders**: replace each from the extraction (names: Rule 7's table). No signal: leave the placeholder and log `<NOT-DETECTED: …>`.
- **engineering-principles.md**: each section has an **Applies when** line. It does not hold against § Architecture and § Base classes: keep the heading and replace the body with `_Not applicable to this project: <reason from the profile>._`
- **Workflow files** (git workflow, documentation, review flow) name no classes. Cite the team's own ways: PR template, commit format, review time, branches (`_extracted-codebase.md` § Recent activity, `_extracted-business.md` § Constraints). At least three lines that are true only here.

## Marker safety contract

1. **Write only between the markers.** Everything outside stays the same, byte for byte. The marker lines themselves are never edited.
2. **Hash the outside before and after.** Take SHA-256 of the bytes before the start marker plus those after the end marker; write the whole new file in one go (temporary file, then rename); read it again; hash again. Different: put the old bytes back, log `ROLLBACK-MARKER-DRIFT`, go on to the next file. Never leave a half-written file.
3. No markers in a REFINE target: log `MARKERS-MISSING` (round one failed there) and skip it.
4. One writer per file.
5. **Cross-mode marker semantics.** A file has one pair at most:
   - `<!-- project-specific:start -->` / `<!-- project-specific:end -->`: `.claude/{rules,commands,agents,skills}`, written in 4.6 and 4.6-DEEP.
   - `<!-- refine-enriched:start -->` / `<!-- refine-enriched:end -->`: `ai/*.md`, written in 4.7-DEEP.
   - `<!-- generated:start -->` / `<!-- generated:end -->`: other tools' files, written in 4.8 and 4.8-DEEP.

## Decision log: `.claude/_phase-4-6-decisions.md`

One row per file taken by hand, deletions included, and one line with the counts of what `apply-anchors.sh` did. Files left as shipped get no row. No log at all halts the run at Phase 5.3.

```markdown
# Phase 4.6 Decision Log

## Round one — <mode> (<YYYY-MM-DD HH:MM>)

| File | Decision | Reason | Identifiers cited |
|---|---|---|---|
| `.claude/rules/<name>.md` | CHANGE-anchor | <what was found> | `<Base>@<path>` |

### Summary (round one)
- CHANGE-anchor / CHANGE-anchor-with-warn / LEAVE-with-redirect / LEAVE-delete: <count each>
- Total pack-added: <N> files
- EXTRACTION-WEAK flags: <K>
- SAMPLED-sourced anchors: <M> (blocks with at least one sampled line)
```

## Round two, in short

Matrices, log tables and error cases: `references/refine-and-adapters.md`.

- **REFINE** decides `ANCHOR-DEEP`, `LEAVE-DEEP`, `LEAVE-DEEP-IDEMPOTENT`, `NEW-FILE`, or `CHANGE-anchor-with-warn`. It logs under `## REFINE — round two (<YYYY-MM-DD HH:MM>)`.
- **ADAPTER-SYNC** (Phase 4.8-DEEP) decides `RE-TRANSLATED`, `INDEX-REFRESHED`, `SKIPPED-NO-CHANGES`, `NO-OP-ADAPTER`, `MARKERS-INJECTED-ADAPTER`, `ROLLBACK-MARKER-DRIFT`, or `NEEDS-FULL-PHASE-4.8`. It logs in `.claude/_phase-4-8-decisions.md`, one row per affected file and adapter.

Before returning: every file marked changed has one marker pair and a matching outside hash; what was not done, and why, is in the log.
