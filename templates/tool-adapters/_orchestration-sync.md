# What changes when a big command runs outside Claude Code

Open this page when you copy one of these commands to another tool: `/migrate`, `/optimize`, `/polish`, `/align`, `/refactor`, `/unify-surfaces`, `/audit`, `/upgrade-dep`, `/roadmap`, `/task`, `/delegate`, `/recall`.

How each tool names and starts a command is on its own page (`<tool>/adapter.md`). The command file itself is copied whole. This page only says what else must come along, and which command owns a finding.

## Command boundary table

| Command | What it does | What it never does |
|---|---|---|
| `/align` | brings code back to rules the project already declares, in place | never invents a convention or a token |
| `/polish` | adds finish the project lacks: new tokens, missing states, one shape for errors, paging and names, a consistent schema | does not restructure |
| `/optimize` | finds structure problems first (Phase 0), then speed with a measured before and after | no speed claim without a number |
| `/refactor` | one of ten moves on a named target, behaviour unchanged | no new behaviour |
| `/unify-surfaces` | puts every surface of one kind behind one implementation. Web and React Native screens, seven kinds | an API, a schema or a native app: those go to `/polish` |
| `/audit` | ranks everything on eight axes, then fixes when the person typed `/audit` itself | asked in plain words, or through `/do`: it stops after the ranking and asks. `--assess` and `--plan-only` write no code |
| `/upgrade-dep` | moves a dependency, framework or runtime to a named version | never two majors at once |
| `/roadmap` | plans what is intended and not built yet | only `--build` changes code, one phase at a time |

`/task`, `/delegate`, `/merge-to` and `/upgrade-dep` own no kind of finding.

**When two commands could take the same finding:**

| Finding | Owner |
|---|---|
| A token or a11y pattern exists and is not used | `/align` |
| No token or pattern exists yet | `/polish` |
| A layer is crossed, and a written rule forbids it | `/align`; a structural fix goes to `/optimize` |
| A layer is crossed, and no rule says so yet | `/optimize` |
| Clean code or SOLID, found by reading | `/optimize`. A named project idiom ignored: `/align` |
| Endpoints that differ from each other | `/polish` |
| An endpoint that breaks its declared contract | `/backend-fix` |
| One kind of surface built many ways | `/unify-surfaces` |
| Slowness: find | `/optimize`; rank with `/audit`; close with `/perf-fix` or `/db-fix`, never `/align` |
| Security | `/security-fix`, never `/align` |
| Docs in `ai/` that no longer match the code | `/audit-knowledge`, then `/refresh-knowledge --from-audit` |
| A convention a tool proposed (`refine-enriched`) | a person approves it first. Until then no command enforces it |

**Order when several are needed:** `/upgrade-dep`, `/audit --assess`, `/optimize`, `/align`, `/polish`, then `/learn-from-task`.

## What every copy keeps

- Every stop that waits for a person, every check, and every refusal. A tool that cannot ask stops and prints the question.
- The three closing lines of a run that changed code: `Not validated:`, `Risks:`, `Revert:`. `/delegate` prints only `Not validated:`, `/refactor` only `Revert:`, read-only runs none.
- `## Actionable next steps` at the end of the final report.
- A step that did not run is written `NOT RUN`, never as a pass.

## Scripts to install

The checks are scripts, so they work in any tool that has a shell. Install them in `~/.claude/scripts/`, or in the project's `.claude/scripts/`. No shell: the person runs them, and the report says the check has not run.

| Command | Check | Its files |
|---|---|---|
| `/migrate` | `validate-migration-artifacts.sh` | `ai/migration/`, plus `ai/migrate/progress.md` |
| `/optimize` | `validate-optimize-artifacts.sh` | `ai/optimize/` |
| `/align` | `validate-align-artifacts.sh` | `ai/align/` |
| `/polish` | `validate-polish-artifacts.sh` | `ai/polish/` |
| `/refactor` | `validate-refactor-artifacts.sh` | `ai/refactor/` |
| `/audit` | `validate-audit-artifacts.sh` | `ai/audit/` |
| `/unify-surfaces` | `validate-unify-surfaces-artifacts.sh` (reads the live code) | `ai/unify-surfaces/` |

All take `--quiet --strict`, except polish: it takes `QUIET=1`, `POLISH_DIR` and `PROJECT_KIND` from the environment. Where the tool has an edit hook, run a command's check after an edit under its folder.

**Many rows side by side.** `migrate-parallel.sh`, `optimize-parallel.sh`, `align-parallel.sh`, `polish-parallel.sh` and `audit-parallel.sh`, with `parallel-fan-out.sh` beside them. Always pass `--ledger=<file>` and `--tool=<name>`. They can start `claude`, `codex`, `opencode`, `qwen`, `kimi` and `aider` (`_parallel-tool-config.sh`). `/refactor` and `/unify-surfaces` have none: do the rows in order.

## What a tool without agents or skills does

- **No agents:** the session does the agent's work itself, from `.claude/agents/<name>.md`, one after the other. A judge must not judge its own work: start a new session for the review, or write that the review was not independent.
- **No skills:** it reads `.claude/skills/<name>/SKILL.md` and follows it. The scripts beside a skill are copied with it.
- **No parallel work:** same steps, in order. The result must be the same; only the time differs.

The rest per pack:

| Pack | Page |
|---|---|
| align | [`_align-pack-coverage.md`](_align-pack-coverage.md) |
| migration | [`_migration-pack-coverage.md`](_migration-pack-coverage.md) |
| ui-ux | [`_ui-ux-pack-coverage.md`](_ui-ux-pack-coverage.md) |
| `/audit` | [`_audit-pack-coverage.md`](_audit-pack-coverage.md) |
| `/optimize` | [`_optimize-pack-coverage.md`](_optimize-pack-coverage.md) |
| `/polish` | [`_polish-pack-coverage.md`](_polish-pack-coverage.md) |
| `/refactor` | [`_refactor-pack-coverage.md`](_refactor-pack-coverage.md) |
| `/task` | [`_task-integration-coverage.md`](_task-integration-coverage.md) |
| `/delegate` | [`_delegate-integration-coverage.md`](_delegate-integration-coverage.md) |
| `/recall` and its hook | [`_memory-recall-coverage.md`](_memory-recall-coverage.md) |

## `/upgrade-dep`: four things a copy must not lose

1. The vendor's upgrade guide is read first. None found: stop.
2. The project's own checks are run and green before the first edit.
3. Commits in stages: manifest with lock file, then the codemod alone, then one per breaking change, then config.
4. One major at a time, with every place that pins the version moved together.
