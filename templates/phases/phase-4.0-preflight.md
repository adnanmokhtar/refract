---
phase: 4
sub-phase: "4.0"
name: pack-load-preflight
applies-to-modes: [all]
inputs: [selected-tracks, codebase-profile]
outputs: [pack-load-preflight-report, refused-packs, accepted-packs, minimum-artifacts-table]
exit-criteria: every accepted source has a valid _version.json; baseline in place; copy or author decided per track
runs-before: [4.1, 4.2, 4.8]
imported-by: templates/phases/phase-4-apply.md
---

# 4.0 Check the packs, 4.1 lay the baseline

## 4.0.1 Work list

`_pack-coverage-report.md` and `_study-existing-report.md` are the work. If they are missing, run the preflight of `phase-0-backup-extract.md` § 0.0.

- One missing file in a selected pack is work. An older report, or `_essentials.md`, never proves "already applied".
- REFRESH and UPGRADE: `_refresh-extract.md` feeds the steps. Skip none of it.

| Extract § | Goes into |
|---|---|
| 3, 5, 10 | 4.1: corrections, custom rules, hook differences put back on the baseline |
| 6 | 4.2, and the adapters: custom agents, skills, commands |
| 2, 4, 7 | 4.4 and 4.4b |
| 5 | 4.5: the project block of what is generated |
| 2, 3, 4, 5, 7 | 4.7: they become `ai/` again. ADRs, audits and failures word for word |
| 11 | Each file back where it was, or listed in 12 and in the report as an intentional drop |

## 4.0.3 Check each source

For each selected pack, domain, business domain, overlay and adapter folder under `~/.claude/templates/`:

| Found | Result |
|---|---|
| The folder is missing, or a file in it is empty | error |
| No `_version.json`, or it has no `version`, `kind`, `name` or `min_setup_command` (overlays and adapters: only if they ship one) | error |
| `min_setup_command` is newer than this setup | error |
| `deprecated: true`, no `CHANGELOG.md`, or `--validate-schemas` with no schema | warning |
| A business domain without `factories.md` | warning; error only with `--with-factories` or a factory library in the project |

**Any error: HALT before the first write**, print them all, and fix the source, not this run. Warnings go into the final report. Print the count of sources, warnings and errors.

## Exit-code contract

A script that stops with a code this table does not name is a bug: report it.

| Script | Exit | Meaning | Do |
|---|---:|---|---|
| `run-preflight.sh` | 1 | target missing | HALT |
| `run-preflight.sh` | 2 | wrong usage | HALT, fix the call |
| `apply-baseline-sync.sh` | 1 | target missing | HALT |
| `apply-baseline-sync.sh` | 2 | wrong usage | HALT, fix the call |
| `apply-study-decisions.sh` | 1 | target not found | HALT |
| `apply-study-decisions.sh` | 2 | wrong usage | HALT, fix the call |
| `apply-study-decisions.sh` | 3 | It prints `ERR: study report not found`: nothing was written. Otherwise: files landed, and some rows were refused or rolled back | Report missing: run `study-existing.sh`, then this again. Otherwise **CONTINUE**, and report the `DEFER` rows of `.claude/_merge-decisions.md`. Do not roll back or change flags to make it go away |
| `apply-study-decisions.sh` | 4 | a skill exists in both shapes; nothing written | HALT, run it with `--resolve-shape-conflicts --apply`, then again |
| `apply-study-decisions.sh` | 6 | `merge-decide.py` cannot run; nothing written | HALT, fix python3. Never use `--conservative` silently |
| `apply-anchors.sh` | 1 | target or profile missing; nothing written | HALT |
| `apply-anchors.sh` | 2 | wrong usage | HALT, fix the call |
| `apply-anchors.sh` | 3 | blocks landed, but the profile has none of the five headings | CONTINUE, fix `codebase-profile.md`, run it again |
| `apply-adapter-sync.sh` | 1 | target missing | HALT |
| `apply-adapter-sync.sh` | 2 | wrong usage | HALT, fix the call |
| `apply-adapter-sync.sh` | 3 | files landed; some have frontmatter that does not parse | CONTINUE, fix the named files (often an unquoted `: `), run it again |
| `wire-rule-imports.sh` | 1 | target error | HALT |
| `wire-rule-imports.sh` | 3 | `CLAUDE.md` was written; the always-loaded rules cost more than the budget | CONTINUE, report it |
| `migrate-setup.sh` | 1 | migration or target missing; nothing written | HALT |
| `migrate-setup.sh` | 2 | wrong usage: it takes a migration name, then the target | HALT, fix the call |
| `install-claim.sh` | 2 | wrong usage | HALT, fix the call |
| `install-claim.sh` | 4 | one name, two different texts; nothing of that kind copied | HALT, fix the templates |
| `retarget-probes.sh`, `scope-domain-rules.sh` | 1 | target or its word list missing | HALT |
| `apply-skill-overrides.sh` | 1 | target missing, or `settings.json` is not valid JSON; nothing written | CONTINUE, report it; fix the file and run it again |
| `apply-skill-overrides.sh` | 2 | wrong usage | HALT, fix the call |
| `check-installed-refs.py` | 1 | it printed references to files this project does not have | CONTINUE: point each line at a file that exists, or `--record` it |
| `check-installed-refs.py` | 2 | wrong usage | HALT, fix the call |
| `audit-setup.sh` | 1 | refused: a required check failed | Never call it done. Fix, audit again |
| `audit-setup.sh` | 2 | wrong usage | HALT, fix the call |

## Minimum artifacts per LOAD-BEARING track

The floor is the pack itself: every row of `_pack-coverage-report.md` for a selected track is installed, or has a recorded decision.

1. Only load-bearing and always-on tracks count (`phase-2-profile.md` § 2.6.a). Security is always on. A track that does not apply has no floor.
2. A file this project does not need can be dropped in 4.6 (`LEAVE-delete`, with its reason). Phase 5 does not bring it back.
3. Count per track, never for the whole repo. With `--minimal`, the floor is the track's `_essentials.md`.

## 4.0.7 Required baseline files

`apply-baseline-sync.sh` installs them. After 4.1 they must exist; 5.1 tries once more, then halts.

- `CLAUDE.md`, `.claude/settings.json`. `AGENTS.md` comes with the adapters, the profile from Phase 2
- `.claude/hooks/`: at least `post-edit-check`, `pre-edit-guard`, `guard-destructive`, `session-start`, `update-session-log`, `post-commit-learn`, `post-merge-learn`; and the two shims in `.claude/git-hooks/`
- `.claude/rules/`: `read-before-write`, `read-codebase-deeply`, `code-quality`, `think-simplify-surgical`, `engineering-baseline`
- `ai/`: everything in `templates/repo-baseline/ai/`

## 4.1 Baseline

1. Run `apply-study-decisions.sh`, then `apply-baseline-sync.sh`, as STEP ZERO in `commands/setup-project.md` gives them.
2. If the sync says a hook is NOT WIRED, a guard was withheld, or `VERIFICATION IS OFF`, carry the line into the final report. The person applies `.claude/_proposed-settings-hooks.diff`, or asks for `--wire-hooks`.
3. Make the hooks executable: `chmod +x .claude/hooks/*.sh .claude/git-hooks/*`.
4. **Git hooks**, only inside a git repo. First match wins, and a second run changes nothing:

   | Found | Do |
   |---|---|
   | `.husky/`, a `prepare` script with husky, or `core.hooksPath` in `.husky` | Leave `core.hooksPath` alone. For `post-commit` and `post-merge`: no file in `.husky/`, make one, executable, that runs `.claude/hooks/<hook>-learn.sh`; there is one, append the block below |
   | `core.hooksPath` is another folder | Do not touch it. Tell the person which line to add to which file |
   | A real `.git/hooks/post-commit` or `post-merge` | The same |
   | None of these, or it is ours already | `git config core.hooksPath .claude/git-hooks` |

   ```
   # >>> refract: learning loop (managed) >>>
   "$(git rev-parse --show-toplevel)/.claude/hooks/<hook>-learn.sh" || true
   # <<< refract: learning loop (managed) <<<
   ```

   A block that says `claude-config` instead of `refract` is ours too: leave it.
5. **`.gitignore`**: append what is missing. Then `git rm --cached --quiet <file>` for each one that is tracked, or every commit leaves the tree dirty.

   ```gitignore
   # Local state of the .claude hooks and of setup: never commit.
   .claude/scheduled_tasks.lock
   ai/dynamic/.review-queue
   ai/dynamic/changelog.md
   ai/dynamic/session-log.md
   .claude/_memory-index.json
   .claude/_graph.json
   .claude/backups/
   .claude/plans/*.md
   !.claude/plans/README.md
   .claude/plans/_archive/
   .claude/_telemetry.jsonl
   ```

   A team that wants plans in git removes that line; record it in the study ledger.
6. **Permissions** in `.claude/settings.json`. The baseline ships the read-only allow list and the deny list of destructive commands. Add to `allow` this repo's own lint, test, typecheck and build commands, as `Bash(<command>:*)`. A settings file that was there before: propose the additions, change nothing. Never drop a `deny` row.
7. **Versions**: write `## Setup version` in `.claude/codebase-profile.md`: the setup command's version, and one line per pack and adapter with its `_version.json` version. The drift check reads it.
8. A domain with `factories.md`: make `test/factories/` and `test/fixtures/`.

### Monorepo mode

One git repo: one `.claude/`, one `ai/`, one `CLAUDE.md`. **Do not run setup in each member. Do not give one answer for all of them either.**

- Tracks: the union of the members. Each track's rules are scoped to its `track_roots` (4.2).
- Per member: its entry under `members:` in the profile, its row in `ai/conventions.md`, its Primary in `ai/stack.md`.

### Workspace mode

- The root gets `templates/workspace-baseline/` only: orchestration, `PROJECTS.md`, rules for work across repos, a thin `AGENTS.md` (shapes: `templates/snippets/setup-project-adapters-full.md`). Never a stack's agents, rules or domains.
- Run Phases 2 to 4 in **each member**, with that folder as the target: its own profile, tracks, domains, adapters, `.claude/`, `ai/`, `CLAUDE.md`, `AGENTS.md`.
- Root `PROJECTS.md`: write it from `PROJECTS.md.tpl`, one row per member (path, stack, role). Already there: add the missing rows and flag a row whose folder is gone. Never delete a row.

Members come from Phase 1. Expand the declared list: globs of `pnpm-workspace.yaml`, `workspaces`, `lerna.json`; `nx show projects`; `use` in `go.work`; `members` in `Cargo.toml`; the rows of `PROJECTS.md`. None: the folders with a manifest. An empty list because no workspace file exists is a detection error, not a single repo.

## 4.2 Apply tracks: author or copy

Decide for each track, before any file is written:

- **AUTHOR**: 2.5 found idioms for it, and the pack has `_topics.md`.
- **COPY**: `[EXTRACTION-WEAK]`, no extraction, or no `_topics.md`. `learning` is always copied.

`[SAMPLED]` never changes the choice; its claims arrive as `[inferred:]` and are checked before they become a rule.

Print each track with its mode and coverage, from `## Coverage` in `_extracted-codebase.md`: `backend AUTHOR (3 base classes), 214/1204 files cited (18%)`. Not extracted: `coverage n/a (extraction skipped)`. That is not 100 %.
