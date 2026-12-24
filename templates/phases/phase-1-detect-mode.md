---
phase: 1
name: detect-mode
applies-to-modes: [all]
inputs: [target-repo, user-flags]
outputs: [mode (CREATE | ENHANCE-retrofit | ENHANCE-extend | REFRESH | REFINE | UPGRADE), repo-shape (single | monorepo | workspace)]
exit-criteria: mode and shape decided and announced; members listed
---

# Phase 1: detect mode and shape

Runs before everything, and writes nothing. This page decides which mode; `commands/setup-project.md` § Mode → ceremony says what the mode then runs.

## 1. Look

- Is this a git repo; how many source files.
- What there is of `CLAUDE.md`, `.claude/`, `ai/`.
- Manifests at the root: `package.json`, `pyproject.toml`, `composer.json`, `go.mod`, `Gemfile`, `Cargo.toml`, `mix.exs`, `build.gradle`, `pom.xml`.
- Files that declare members: `pnpm-workspace.yaml`, `package.json` `workspaces`, `lerna.json` `packages`, `nx.json`, `go.work`, `Cargo.toml` `[workspace] members`, `turbo.json`, `PROJECTS.md`.
- Sub-manifests: each folder directly under the root, `apps/`, `packages/`, `services/`, `libs/`, `modules/` and `src/` that has its own manifest. Note if it has its own `.git`. Skip `node_modules dist build out target vendor .git .venv __pycache__ .next coverage`.

## Decide mode

First match wins.

| Signal | Mode |
|---|---|
| `--upgrade`, `.claude/` exists | **UPGRADE**: run `~/.claude/scripts/migrate-setup.sh v1-to-v2 "$TARGET_REPO"` first, read its list, then again with `--apply` (it backs up), then go on as REFRESH. With no `--apply` it writes nothing |
| `--refine`, at least one generated agent, skill, rule or command | **REFINE** |
| `--refresh`, `.claude/` or `ai/` exists | **REFRESH** |
| `--upgrade`, `--refine` or `--refresh` with nothing to work on | Refuse. Suggest plain `/setup-project` |
| No source, no `.claude/`, no `CLAUDE.md`, no `ai/` | **CREATE** |
| Source, but `.claude/` or `ai/` is missing | **ENHANCE-retrofit** |
| `.claude/`, `ai/` and `CLAUDE.md` are all there | **ENHANCE-extend** |
| None of these is clear | Ask ONE question |

Which flag wins when two clash: `templates/quick-start.md`.

`--lightweight` skips 2.7 to 2.12, 4.6 and 4.7, and goes from 4.2 to 5. For a trivial pack addition only.

## Decide shape

Never go to Phase 2 without it: an undecided shape blends the conventions of two packages into one that is wrong for both. First match wins.

| Signal | Shape and members |
|---|---|
| A workspace manifest declares members (`turbo.json` counts only beside another one) | **workspace**: the declared list |
| `PROJECTS.md` at the root with a table of repos | **workspace**: its rows |
| 2 or more sub-manifest folders, and the root is not a git repo or each has its own `.git` | **workspace**: those folders |
| 2 or more sub-manifest folders in one git repo | **monorepo**: those folders |
| A build tool declares 2 or more members in one git repo: `nest-cli.json` (`"monorepo": true`, the `sourceRoot` of each of `projects`), `angular.json` `projects`, `pom.xml` `<modules>`, `settings.gradle[.kts]` `include(...)`, `*.sln` projects, `pubspec.yaml` `workspace:` | **monorepo**: the declared folders. They often have no manifest of their own |
| Root manifest and one sub-manifest folder | **single** |
| Anything else | **single**, members `[.]` |

- **monorepo**: one git repo, so one `.claude/` and one `ai/`. Not recursed. The profile, the conventions and the rule scopes are per member.
- **workspace**: each member commits and ships alone, so setup runs in each one (`phase-4.0-preflight.md` § Workspace mode).

Record the shape, the row that decided it, and for each member `name`, `root` and `manifest`. A member without a manifest gets `(none)`. Phase 2 passes this list on word for word.

Signals that disagree (a manifest declares one member and three folders have one, or `PROJECTS.md` lists a folder that is not there): write `[SHAPE-WEAK: <what conflicts>]` and ask ONE question that names the candidate members.

## Announce

One line: the full mode label, the signal, the shape and its member count. Phase 5 checks the run against this label.

- REFINE adds: number of artifacts, average anchor density and how many are under 70, the queued extractors, the adapters that will be synced.
- REFRESH adds, after Phase 0: the backup path and the number of extracted items.
