---
description: "Use to 'set up Claude here', 'analyze this codebase and generate tooling', 'refresh my setup', 'upgrade the Refract setup'. Installs or refreshes the Claude layer of a repo (rules, commands, agents, hooks, ai/ knowledge) in the mode the repo needs: CREATE, ENHANCE, --refresh, --refine, --upgrade. Not to create a codebase from an idea (/scaffold-project), to re-sync other tools only (/setup-project-adapters), to report health without writing (/setup-project-health), or to run --refine again after a PLATEAU-DEEP verdict."
compatibility: Needs bash, python3 and the framework scripts behind ~/.claude/scripts. Writes across .claude/, ai/, CLAUDE.md and the enabled tools' folders. Not verified outside a POSIX shell.
version: 3.0.0
# hot = every run, warm = the phase that needs it, cold = on demand (templates/import-tiers.md)
imports:
  hot:
    - templates/critical-execution-rules.md
    - templates/decision-engine.md
    - templates/idempotency.md
    - templates/governance/hard-rules.md
  warm:
    - templates/quick-start.md
    - templates/persona.md
    - templates/knowledge-hub.md
    - templates/tracks/_loader.md
    - templates/phases/phase-0-backup-extract.md
    - templates/phases/phase-1-detect-mode.md
    - templates/phases/phase-2-profile.md
    - templates/phases/phase-3-plan.md
    - templates/phases/phase-4-apply.md
    - templates/phases/phase-4.0-preflight.md
    - templates/phases/phase-4.2-apply.md
    - templates/phases/phase-4.6-deep.md
    - templates/phases/phase-4.7-deep.md
    - templates/phases/phase-4.8-deep.md
    - templates/phases/phase-5-verify.md
    - templates/phases/phase-5.0-retry.md
    - templates/phases/phase-5.1-baseline.md
    - templates/phases/phase-5.5-quality.md
    - templates/phases/phase-5-checklist.md
    - templates/phases/phase-6-learn.md
    - templates/observability.md
    - templates/capabilities.md
  cold:
    - templates/phases/phase-4-templates.md
    - templates/canonical-command-template.md
    - templates/appendices.md
related-commands:
  - /setup-project-adapters — re-sync tool adapters
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /setup-project ["<intent>"] [flags]

**The code that exists is the truth. Extract first, plan second, write third.** The repo's base classes, names, layers and test habits
win; a pack fills what is missing and bends to them. What is written about this repo cites its real paths.

Rare cases are in [`setup-project-full.md`](../templates/snippets/setup-project-full.md) (`.claude/templates/snippets/`, else
`~/.claude/templates/snippets/`): open only the section named here.

| Flag | Does |
|---|---|
| none | Detect the mode |
| `--create` `--enhance` `--refresh` `--refine` `--upgrade` | Force the mode |
| `--dry-run` | Stops at the plan. Writes the backup, the reports and the Phase 2 profile, nothing else |
| `--yes` | Approves the plan in advance |
| `--include=<pack>` | **Adds** a pack; never narrows the run. `--refresh --include=x` does both |
| `--tools=<list>` · `--add-tool=<name>` | Which other tools to write for · add one |
| `--no-adapters` | Skip the other tools' files; pass it to the audit too |
| `--lightweight` | A small top-up: no deep extraction, no re-anchoring. The report says what was sampled |
| `--max-subagents=<N>` | Cap on REFINE's helpers (default 8) |
| `--diff` · `--validate-schemas` | Pack drift only · check the JSON configs only. No writes |
| `--health` | Runs `/setup-project-health` and writes nothing |

The other flags and which wins when two clash: `templates/quick-start.md`.

## STEP ZERO: the order of every run

Read `templates/critical-execution-rules.md` first, then each phase file only when its step comes. `$TARGET_REPO` is named in every call,
never defaulted; for a repo you are not standing in, open sheet § *Another repo*. The working tree is clean before you start:
git is the way back. No git: offer `git init` and a commit.

1. **Phase 1, detect the mode and shape** (`templates/phases/phase-1-detect-mode.md`). Reads only. Say the mode.
2. **Phase 0.0, preflight, in every mode.** Pass the mode, or it defaults to `refresh`, and this run's `--dry-run`; no packs, it detects them.

   ```bash
   ~/.claude/scripts/run-preflight.sh "$TARGET_REPO" --mode=$MODE
   ```

   Without `--dry-run` it also adds to `.mcp.json` and to an existing profile's track list, and retires merged agents. It
   backs up what exists and writes four reports into `.claude/`, which are Phase 4's work list: `_pack-coverage-report.md`,
   `_refresh-extract.md`, `_study-existing-report.md`, `_codebase-scan.md` (fill its open sections; section 15 needs at least 3
   recommendations).
3. **Phase 0.1–0.2, extract prior knowledge**: REFRESH, REFINE and UPGRADE only (`phase-0-backup-extract.md`). Fill
   `_refresh-extract.md`.
4. **Phase 2, profile the code** (`phase-2-profile.md`): `.claude/codebase-profile.md`. CREATE profiles the prompt.
5. **Phase 3, plan** (`phase-3-plan.md`): show what is added, merged, kept and skipped. Ask only what nothing in the repo answers, once.
   **Wait for the person's OK before anything is applied** (`--yes` is that OK).
6. **Phase 4, apply** (`phase-4-apply.md` names the file of each sub-step). These scripts MUST run, in this order:

   ```bash
   ~/.claude/scripts/apply-study-decisions.sh "$TARGET_REPO" --apply                 # 4.1
   ~/.claude/scripts/apply-baseline-sync.sh "$TARGET_REPO" --apply --mode=$MODE      # 4.1
   ~/.claude/scripts/apply-anchors.sh "$TARGET_REPO" --apply                         # 4.6, after every copy of 4.2 to 4.5
   python3 ~/.claude/scripts/check-installed-refs.py "$TARGET_REPO"                  # 4.6
   ```

   - The first adds missing files and merges changed ones. A line the framework never wrote is the team's and stays byte for byte;
     what it cannot decide is DEFERRED to you. Sheet § *Study rows*.
   - The second installs hooks and settings and calls `wire-rule-imports.sh`. Copy its
     `askPolicy: not set` line into the report; never set it for the team.
   - The third writes a block where a file's subject is in this code, and nowhere else.
   - The last lists each command or rule a file names that is not here, and its pack. Point the line at one that is, or
     add `--record`.
   - A non-zero exit: `phase-4.0-preflight.md` § Exit-code contract says halt or go on.
7. **Phase 5, verify** (`phase-5-verify.md`). Audit, sync the adapters, audit again. First run the sync without `--apply`: a hand-edited file
   in its `REFRESH` rows is about to be replaced; report it with its backup.

   ```bash
   ~/.claude/scripts/audit-setup.sh "$TARGET_REPO" --mode=$MODE
   ~/.claude/scripts/apply-adapter-sync.sh "$TARGET_REPO" --apply
   ~/.claude/scripts/audit-setup.sh "$TARGET_REPO" --mode=$MODE
   ```

   In the first audit a C2m or C2h failure only means the adapters have not run. The **last** audit's exit code is the verdict. For each
   `MISSING-AUTHOR` row, read `~/.claude/commands/setup-project-adapters.md`, do it in this session, then audit once more.

   Adapters are skipped only by `--no-adapters` (add it to both audits), `claude_config.adapters: false` in `.claude/settings.json`,
   or no other tool enabled.
8. **Report**: mode, files added / merged / kept / deferred, the audit's last lines, what needs the person, the backup path. Then Phase 6
   (`phase-6-learn.md`) keeps it current.

## Mode → ceremony

| Mode | When | What it does |
|---|---|---|
| CREATE | No source and no setup | Every step, full anchoring; writes the recommended `askPolicy` |
| ENHANCE-retrofit | Source, but `.claude/` or `ai/` missing | Profile, then add. Whatever exists is backed up |
| ENHANCE-extend | Full setup, no flag: the common case | The same, and each `_study-existing-report.md` row is settled; the project's richer file wins |
| REFRESH | `--refresh` | Backup, extract, study; every flagged row is APPLIED or recorded in the ledger |
| REFINE | `--refine` | Deepens shallow project-specific blocks only |
| UPGRADE | `--upgrade` | `~/.claude/scripts/migrate-setup.sh v1-to-v2 "$TARGET_REPO"`, read its list, again with `--apply`, before step 2; then REFRESH |

A row you decide not to apply goes in `.claude/_refresh-decisions.md` with its reason (sheet § *The ledger*), never only in the chat.

## Never report success when

1. The last audit is not 0.
2. A project block is empty, a placeholder, or names things this repo does not have (another project's names included).
3. One of the scripts above did not run, or another mode's steps did. No script checks this.
4. Adapters are enabled and their files are missing.
5. A decision or pattern file in the backup is gone from the repo.

"No work to do" needs all four at zero: new intent, missing files, drift, and pack files absent from the repo.

## Critical Execution Rule 4: the standalone-tool guarantee

Each enabled tool works **without `.claude/` present**, in its own native format. Two anti-patterns are refused: a **thin stub** that only
points back at `.claude/`, and a file left at a path the tool no longer reads (`.cursor/rules/command-<name>.mdc`; Cursor
reads `.cursor/commands/`).

## Deep REFINE (`--refine`)

A second round after a finished setup. It rewrites only project-specific blocks; what people wrote stays. 2.7–2.12 are in
`phase-2-profile.md`, the others in their own `templates/phases/` file. Order: 2.7–2.12, then 4.6-DEEP → 4.7-DEEP → 4.8-DEEP, then 5.5.

### Phase 2.7 entities
`extract-domain-entities-deeply`
### Phase 2.8 architecture
`extract-architecture-deeply`
### Phase 2.9 flows
`extract-flows-deeply`
### Phase 2.10 conventions
`extract-conventions-emerging`
### Phase 2.11 hot paths
`extract-hotpaths`
### Phase 2.12 failures
`extract-failures-from-history` (`--include-incidents=<path>` adds postmortems)
### Phase 4.6-DEEP blocks
`compute-anchor-density` finds the shallow ones, `apply-pack-adaptation` rewrites them.
### Phase 4.7-DEEP `ai/`
`--include-runbooks` also writes `ai/runbooks/<flow>.md`.
### Phase 4.8-DEEP adapters
Only for what changed; log in `.claude/_phase-4-8-decisions.md`.
### Phase 5.5 score
`.claude/_setup-quality.md` and one verdict: **PLATEAU-DEEP** (anchored: stop refining until the code grows; exit 0), **PLATEAU-WEAK** (no
more signal but shallow: name the weak phases; exit 2), **NOT-PLATEAU** (run it again). Thresholds: `phase-5.5-quality.md`.
