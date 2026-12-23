# Commands reference

User-facing reference for every top-level command in `commands/`. Source of truth: this file. Sync to `~/.claude/` is symlink-managed, so changes here apply live.

> **Quick index:** for a terse one-row-per-command cheat sheet of **every** command (core + packs + domains + baseline) with flags + a usage example, see [`CHEATSHEET.md`](CHEATSHEET.md). It is **generated** from the command files by `scripts/gen-cheatsheet.py` (CI gate `verify-cheatsheet.sh` keeps it in sync) — read it, don't hand-edit it.

## Table of contents

- [Commands at a glance](#commands-at-a-glance)
- Setup family
  - [`/setup-project`](#setup-project)
  - [`/setup-project-adapters`](#setup-project-adapters)
  - [`/setup-project-health`](#setup-project-health)
  - [`/scaffold-project`](#scaffold-project)
  - [`/refine-prompt`](#refine-prompt)
- Simple-surface (whole-project, multi-area, deep multi-agent)
  - [`/roadmap`](#roadmap)
  - [`/migrate`](#migrate)
  - [`/upgrade-dep`](#upgrade-dep)
  - [`/align`](#align)
  - [`/optimize`](#optimize)
  - [`/refactor`](#refactor)
  - [`/polish`](#polish)
  - [`/audit`](#audit)
  - [`/unify-surfaces`](#unify-surfaces)
- Meta
  - [`/do`](#do)
  - [`/task`](#task)
  - [`/merge-to`](#merge-to)
  - [`/delegate`](#delegate)
  - [`/learn-from-task`](#learn-from-task)
  - [`/eval`](#eval)
  - [`/recall`](#recall)
- [Generated commands (in target repo)](#generated-commands-in-target-repo)
- [Workflows](#workflows) — see also [`docs/REFERENCE.md`](REFERENCE.md) for the canonical end-to-end walkthroughs
- [Hard rules summary](#hard-rules-summary)
- [Where things live](#where-things-live)

---

## Commands at a glance

| Command                       | Purpose                                                                | Read-only? |
|-------------------------------|------------------------------------------------------------------------|------------|
| `/setup-project`              | Scaffold or enhance a project. The brain.                              | No (writes) |
| `/setup-project-adapters`     | Re-sync tool adapters (Cursor / OpenCode / Aider…).                    | No (writes) |
| `/setup-project-health`       | Drift / staleness / budget report.                                     | **Yes** |
| `/scaffold-project`           | Generate a working project from scratch (prompt → stack → boot).       | No (writes) |
| `/refine-prompt`              | Turn any rough idea into a deep, execution-ready prompt for the right command (output-only). | No (writes ai/ only) |
| `/roadmap [<scope>]`          | Phased completion plan for an unfinished project — maps every missing / stubbed / half-wired feature (six detectors), sized + dependency-phased into `ai/roadmap/plan.md`. `--build [<N>]` builds ONE phase per run, halting at a phase gate. | Plan default; `--build` writes |
| `/migrate [<scope>]`          | One-command V1→V2 port. Deep multi-agent. Brief output.                | No (writes) |
| `/upgrade-dep <target>[@<ver>]` | One-command dependency / framework / runtime upgrade, any ecosystem. Classifies the span, cites the vendor's breaking-change guide, pins a parity oracle BEFORE editing, runs the official codemod into its own commit, sweeps the residue, verifies against the oracle. Majors one at a time; runtime pins (CI / image / engines / deploy) move together or it halts. | No (writes) |
| `/align [<scope>]`            | One-command convention drift sweep.                                    | No (writes) |
| `/optimize [<scope>]`         | One-command architectural diagnosis + tactical sweep.                  | No (writes) |
| `/refactor [<scope>]`        | Targeted behaviour-preserving refactor (Fowler verbs only); not whole-project. See [`commands/refactor.md`](../commands/refactor.md). | No (writes) |
| `/polish [<scope>]`           | One-command UI/UX + API + schema + platform polish.                    | No (writes) |
| `/audit [<scope>]`            | One-command full-stack engineering audit — architecture / SOLID / clean code / security / DB perf / runtime perf / scale + resilience / infra / observability. Cross-axis ranked plan + parallel fixes. Scale-first. **Three modes**: default (scan + rank + fix), `--plan-only` (ranked fix-plan for executor handoff), `--assess` (8-section senior-engineer narrative report — what's good / improve / unify / extract / simplify / redesign / remove / optimize — read-only, for reader handoff). | No (writes) |
| `/unify-surfaces [<scope>]`   | One-command surface-type unification (frontend-*). Tables / forms / headers / tabs / filters / buttons / validation. For each: inventory every consumer, decide canonical wrapper, extract or extend, migrate every consumer in one cascade-rewrite commit. Validation extracts a 3-part pipeline (composable + `<ErrorList>` + API-error mapper). Sibling to `/polish` (axis-typed); this is surface-type-typed. | No (writes) |
| `/do <description>`           | Universal meta-router → dispatches to the right specialized command.   | Routes only |
| `/task <ref>`                 | Provider-agnostic task executor — Trello / Jira / Linear / GitHub Issue (URL, key, or `next`) → fetch title + description + attachments + checklist → execute via `/do` → write status back (in-progress → comment → done). Per-repo provider via `.env` + MCP from `detect-mcp.sh`. | No (writes + updates the card/issue) |
| `/merge-to <target> [<PRs>]`  | Merge the PRs you name (numbers or words) into an integration or release branch, after checking the combination — migration order, conflicts on a merge branch, the tests the incoming diff reaches, changed code no test runs, a read-only overlap review. Level D: you type it. | No (merges) |
| `/delegate <task>`            | Dispatch ONE bounded task to a **different** AI coding CLI (`claude` / `codex` / `cursor-agent` / `opencode` / `aider` / `cline` / `gemini` / `kimi` / `qwen` / `copilot`), then review its diff and commit it yourself. The relay never commits. Read-only is a tri-state tripwire, never a guarantee. Backed by `scripts/delegate-relay.sh`. | No (the other CLI writes; nothing is committed) |
| `/learn-from-task`            | Promote learnings into `ai/` (Phase 6 manual entry).                   | Managed blocks |
| `/eval`                       | Grade the knowledge base — replay saved eval cases (scenario + answer key + `guards:`) against the current `ai/` + `.claude/rules/`, score each, append a run to `ai/evals/_scorecard.md`, feed FAIL/REGRESS to `ai/dynamic/learnings.md`. The measurement half of the loop `/learn-from-task` opens. `--case` / `--coverage` / `--seed`. | No (writes scorecard + learnings) |
| `/recall <query>`             | Retrieval over the memory the learning loop already writes — the same stdlib BM25 that indexes the pack corpus, pointed at `ai/`. Ranked `path:line` pointers, never a paraphrase; `ai/failures/_index.md` finally has a read path. `--kind` / `--owner` / `--since` / `--limit` / `--format` / `--catalog`. | **Yes** (read-only) |

Generated commands ship INTO target repos when a track is selected: `/add-endpoint`, `/add-module`, `/add-feature`, `/fix-bug`, `/review-changes`, `/migration-status`, `/port-feature`, etc. See [Generated commands](#generated-commands-in-target-repo).

**Visibility levels** ([`templates/governance/visibility-levels.json`](../templates/governance/visibility-levels.json)). Claude Code lists every installed command and skill, with its description, in one listing capped at 1% of the context window (8,000 chars at 200K); past that it truncates descriptions to bare names. So each command sits at one of three levels:

- **A — front door** (`/do`, `/add-feature`, `/fix-bug`, `/review-changes`, `/security-audit`): listed with the full description.
- **B — routable** (everything else): `/setup-project` writes `"skillOverrides": {"<name>": "name-only", …}` into the project's `.claude/settings.json` (Phase 4.2.e, [`scripts/apply-skill-overrides.sh`](../scripts/apply-skill-overrides.sh) — adds entries, never changes one the owner set). Listed by name; `/do` reads the description from disk and routes to it by name. Claude Code does not apply `skillOverrides` to plugin-sourced skills, so a plugin install stays fully listed.
- **D — irreversible** (frontmatter `disable-model-invocation: true`): `/deploy-stage`, `/rollback-deploy`, `/provision-tier`, `/security-live-scan`, `/migrate`, `/migration-fast`, `/migration-phase`, `/migration-sync`, `/migration-rollback`, `/migration-park`, `/migration-unpark`, `/migration-deprecate`, `/migration-promote-tier`, `/delegate`, `/setup-project`, `/setup-project-adapters`. Not listed, refused by the Skill tool, never preloaded into a subagent: **you type them**. `/do` and `/task --to=` print them instead of running them.

`scripts/lint-description-budget.sh --print` simulates three installs against that budget; `--target=<repo>` reports a real one.

**SOLID + clean-code discipline:** commands that write or refactor code point Phase 3 at [`templates/governance/core-discipline.md`](../templates/governance/core-discipline.md) (single pointer to `align-discipline` + engineering/quality principles). Universal Phase 3 file list: [`templates/snippets/phase-3-always-reads.md`](../templates/snippets/phase-3-always-reads.md).

---

## `/setup-project`

The orchestrator. Detects mode, runs phases, applies tracks, generates project-specific output.

### Modes

| Mode      | When                                          | What it does                                                                  |
|-----------|------------------------------------------------|-------------------------------------------------------------------------------|
| `CREATE`  | Empty folder + prompt                          | Full scaffold from prompt. Architecture, schema, phase plan, all tooling.     |
| `ENHANCE` | Existing codebase, no prior setup OR partial   | **Adds what's missing.** Doesn't overwrite custom work. Round one.            |
| `REFRESH` | Existing setup is stale or pre-dates this cmd  | Backup (deterministic, in preflight) → extract knowledge → re-detect → study → apply or ledger-reject every flagged row → reconciliation audit. Brings the install to the current Refract: every installed file that differs from its pack file goes to `merge-decide.py`, which three-way merges it against its exact base — the pack version a committed version of the file equals — so every project line is kept and a clash keeps the project's side, listed in `.claude/_merge-decisions.md`; a file the project edited with no exact base → DEFER, listed, never woven. Preserves ADRs + corrections. Rejections persist in `.claude/_refresh-decisions.md` — never re-proposed; kept-ours/resolved rows re-open only when the pack source actually changes; each row is updated where it stands, so a second refresh writes nothing. No hook entry or permission denial is merged into a `.claude/settings.json` you edited: the ones it lacks go to `.claude/_proposed-settings-hooks.diff`. |
| `REFINE`  | Round-two deepening pass                       | Reads code deeply (Phases 2.7–2.12). Rewrites only `## Project-specific` blocks. Idempotent — exits with "plateau reached" when no further refinement available. Never a bare `## Plateau reached`: the verdict is always tagged `PLATEAU-DEEP` / `PLATEAU-WEAK`, and every WEAK carries `reason: signal \| score \| coverage`. |
| `UPGRADE` | `--upgrade` **and** an existing `.claude/`      | Runs `~/.claude/scripts/migrate-setup.sh` first to migrate the setup artifacts from their recorded version to the current schema (idempotent, backs up first), **then continues as REFRESH**. It is not a silent fall-through to ENHANCE. `--upgrade` with no existing `.claude/` is a user error — use plain `/setup-project` (CREATE). |

Phase 1 detects which mode applies by scanning the target repo. You can force a mode with `--create` / `--enhance` / `--refresh` / `--refine` / `--upgrade` (`templates/phases/phase-1-detect-mode.md`). Mode drift halts.

### Flags (full list)

#### Universal

| Flag             | Meaning                                                                    | Default |
|------------------|----------------------------------------------------------------------------|---------|
| `--dry-run`      | Preview the plan; write nothing.                                            | off     |
| `--plan`         | **Plan-only mode.** Runs phases 1-3, expands plan via Phase 3.5, writes `.claude/plans/<command>-<slug>-<ts>.md`, exits BEFORE generation. The plan file is the handoff artifact for any tool (Cursor / OpenCode / Aider / a human). Execute it in-place with `/execute-plan <file>` (executors default to Sonnet — pairs with an Opus planning pass); `/verify-plan <file>` audits drift afterwards. Full loop: `--plan` → `/execute-plan` → `/verify-plan`. **Universal — also works on every generated command** (`/add-feature --plan`, `/fix-bug --plan`, etc.). | off |
| `--no-telemetry` | Disable local telemetry (`.claude/_telemetry.jsonl`).                       | off     |
| `--lightweight`  | Skip Phases 2.7–2.12 (deep extraction) and 4.6/4.7 (re-anchoring); jump from 4.2-apply straight to 5-verify. ~80% faster, no anchor-density refinement. Phase 2.5 also caps at 3 base classes — and **records that cap** as `[SAMPLED: 3/<bases with ≥3 extenders> bases]` rather than applying it silently, so a lightweight run cannot read as a complete one. Pass it through to the audit too (`audit-setup.sh … --lightweight`), which exempts the C2i `ai/`-populate gate. | off (full ceremony) |
| `--no-adapters`  | The **only** sanctioned key for skipping the M34 adapter chain (besides `claude_config.adapters: false` in settings.json, or zero adapters enabled). Pass it through to the audit (`audit-setup.sh … --no-adapters`) so C2m records the skip instead of failing the run. | off |

#### Mode forcing

| Flag         | Meaning                                                | Default     |
|--------------|--------------------------------------------------------|-------------|
| `--create`   | Force CREATE mode.                                     | auto-detect |
| `--enhance`  | Force ENHANCE mode.                                    | auto-detect |
| `--refresh`  | Force REFRESH mode (requires existing setup).          | auto-detect |
| `--refine`   | Force REFINE mode (requires existing setup).           | auto-detect |
| `--upgrade`  | Migrate the recorded setup schema forward (`migrate-setup.sh`), then run as REFRESH. Requires existing setup. | auto-detect |

#### Track + signal selection

| Flag                    | Meaning                                                                     | Default |
|-------------------------|-----------------------------------------------------------------------------|---------|
| `--include=<signal>`    | Force-apply a **technical-signal** pack even if not detected. Comma-separated for multiple. Valid keys: every signal in `~/.claude/templates/domains/_registry.md`. Examples: `multi-tenant`, `webhook`, `payment`, `feature-flags`, `background-jobs`, `migration`, `align`. | off |
| `--minimal`             | Focused setup — copies only `_essentials.md` per track (~30% of full pack). Best for MVPs / prototypes. Upgrade later via `--enhance` to add the rest. | off |
| `--force-replace-all`   | Bypass merge matrix; overwrite every overlap with pack version.            | off     |
| `--force-keep-all`      | Bypass merge matrix; never overwrite existing files.                       | off     |

#### Tool adapters

| Flag                    | Meaning                                                                     | Default |
|-------------------------|-----------------------------------------------------------------------------|---------|
| `--tools=<list\|auto>`  | Tool adapters to generate. List: `--tools=claude-code,cursor,aider`. `auto`: detect existing adapters. | `claude-code` (CREATE) / `auto` (ENHANCE/REFRESH) |
| `--add-tool=<name>`     | Add ONE tool adapter on top of existing (ENHANCE-only).                    | —       |

#### Backup / safety (REFRESH-only)

| Flag                   | Meaning                                                                       | Default |
|------------------------|-------------------------------------------------------------------------------|---------|
| `--no-backup`          | **Dangerous.** Skip the Phase 0 full backup (tarball). Refused unless explicitly confirmed in plan. M35: the preflight safety-copy (`.claude/` + `ai/` + CLAUDE.md) is always taken regardless. | off (backup ON in REFRESH) |
| `--backup-dir=<path>`  | Override default backup location (`.claude/backups/<YYYYMMDD-HHmm>/`).        | default |

#### REFINE-only

| Flag                              | Meaning                                                                                                                              | Default |
|-----------------------------------|--------------------------------------------------------------------------------------------------------------------------------------|---------|
| `--max-subagents=<N>`             | Cost cap for parallel Explore / re-anchor / adapter-sync subagents during Phases 2.7–2.12 + 4.6-DEEP + 4.8-DEEP.                   | 8       |
| `--include-incidents=<path>`      | Path to postmortem docs (e.g. `docs/postmortems/`). Phase 2.12 reads them in addition to git log. Names + dollar amounts sanitized. | off     |
| `--include-runbooks`              | Allow Phase 4.7-DEEP to write `ai/runbooks/<flow>.md` from Phase 2.9 flow narrations.                                                | off     |
| `--plateau-delta=<N>`             | Plateau-classifier threshold (max artifacts whose anchor-density changed by ≥5 between runs). Lower = stricter.                      | 2       |
| `--plateau-consumed=<F>`          | Plateau threshold for consumed deep-extraction signal (`STRONG_phases / TOTAL_phases`). 0.0–1.0.                                     | 0.85    |
| `--plateau-score=<N>`             | Plateau threshold for `avg_score`. Below this, classifier emits PLATEAU-WEAK ("anchored, but shallow").                              | 80      |

**No threshold makes `PLATEAU-DEEP` reachable while extraction is still sampled.** While `.claude/_extracted-codebase.md` carries any `[SAMPLED: <seen>/<present> <unit>]` marker, the verdict is `PLATEAU-WEAK` with `reason: coverage` and the run exits `2` — **even on a high average**, because the verdict outranks the score and the 81 was scored over the part of the source that was read. The three WEAK reasons want three different actions: `signal` → grow the codebase; `score` → the generators failed on a substrate that *was* consumed; `coverage` → the code is already there and simply was not read, so raise the sample (re-run without `--lightweight`, or raise the per-category sample in `extract-codebase-overview § Step 8`) or record `coverage-accepted:` in `.claude/_setup-quality.md`. Full walkthrough in [`docs/REFERENCE.md § [SAMPLED]`](REFERENCE.md#sampled--extraction-read-part-of-your-repo-and-said-so).

#### Read-only utilities

| Flag                  | Meaning                                                                              | Default |
|-----------------------|--------------------------------------------------------------------------------------|---------|
| `--diff`              | Show pack/template version drift between recorded versions and current `~/.claude/templates/`. Read-only. | off |
| `--health`            | Compute setup health score and exit. Read-only. (Same as `/setup-project-health`.)   | off     |
| `--validate-schemas`  | Validate every generated JSON config against `~/.claude/templates/schemas/`.         | off     |

#### UX

| Flag                    | Meaning                                                                                  | Default |
|-------------------------|------------------------------------------------------------------------------------------|---------|
| `--wizard`              | Interactive Q&A mode. Step-by-step with mock previews. Best for new team members.        | off     |
| `--lang=<ar\|en\|auto>` | Language for setup prompts + bilingual headers in CLAUDE.md / AGENTS.md. `auto` reads `$LANG`. | `auto`  |

### Flag combinations + conflicts

| Combination                          | Behavior                                                                                         |
|--------------------------------------|--------------------------------------------------------------------------------------------------|
| `--create` + `--enhance`             | **Refused.** Pick one mode.                                                                       |
| `--create` + `--refresh`             | **Refused.** REFRESH requires existing setup.                                                     |
| `--enhance` + `--refresh`            | REFRESH wins (it's the strict superset). Warns user.                                              |
| `--enhance` + `--refine`             | Pipeline: ENHANCE first (fill gaps), then REFINE (deepen). Common pattern for half-set-up legacy. |
| `--refresh` + `--refine`             | REFRESH wins. Warns to run `--refine` afterwards if artifacts still feel generic.                |
| `--refine` + `--force-replace-all`   | **Refused.** REFINE preserves user-authored sections; force-replace contradicts that.            |
| `--refine` + `--force-keep-all`      | REFINE wins for `## Project-specific` blocks. Force-keep applies to user-authored sections.       |
| `--refine` + `--minimal`             | Allowed. Keeps minimal scope, deepens essentials.                                                |
| `--refine` + `--dry-run`             | Allowed. Shows per-artifact anchor-density delta + proposed rewrites; no writes.                  |
| `--force-replace-all` + `--force-keep-all` | **Refused.**                                                                                |
| `--force-keep-all` + `--refresh`     | **Refused.** Defeats refresh's purpose. Use `--enhance` instead.                                  |
| `--no-backup` + `--refresh`          | Allowed but requires explicit confirmation in plan.                                              |
| `--no-backup` without `--refresh`    | **Refused.** REFRESH-only flag.                                                                   |
| `--diff` + any write flag            | `--diff` is read-only; write flags ignored. Warn.                                                |
| `--health` + any write flag          | Same as `--diff`.                                                                                 |
| `--include-incidents` without `--refine` | **Refused.** REFINE-only.                                                                     |
| `--include-runbooks` without `--refine` | **Refused.** REFINE-only.                                                                      |
| `--max-subagents` outside REFINE     | Ignored. Warns.                                                                                  |
| `--max-subagents=0` or negative      | **Refused.** N=1 allowed (forces serial REFINE) but warns.                                       |
| `--minimal` + `--enhance` (mature project) | Ignored — won't shrink. Warns.                                                            |
| `--minimal` + `--refresh`            | Allowed. REFRESH downgrades to essentials. Warns. Extracted knowledge still preserved.            |
| `--wizard` + prompt                  | Both apply. Prompt seeds first wizard answer.                                                    |
| `--wizard` + `--dry-run`             | Wizard completes; plan shown; no writes.                                                         |
| `--lang=ar` + workspace cascade      | Sub-projects also get `--lang=ar`.                                                                |

---

## `/setup-project-adapters`

Re-syncs tool adapters AFTER `/setup-project` produced source artifacts. Translates `.claude/rules/`, `.claude/commands/`, `.claude/agents/`, `.claude/skills/` into each enabled tool's native shape.

```
/setup-project-adapters
```

Use when:
- Adding a new tool adapter to a repo already set up.
- Re-syncing after `--upgrade` changes source artifacts.
- After editing `ai/conventions.md` or `.claude/rules/*` — push the change to non-Claude tools.

Per-adapter completeness contract (every adapter MUST translate all 4 artifact types or document a gap-disclosure): see Phase 4.8.0 in this command's source file.

**Flag**: `--legacy-opencode` — additionally mirror commands into the `commands` block of `opencode.json`. Off by default; the native `.opencode/commands/<name>.md` folder is the current shape.

---

## `/setup-project-health`

Read-only health reporter. Exits `0` healthy / `1` needs-attention. Never writes.

```
/setup-project-health
```

Checks:
1. Digest freshness (`_session-digest.md` age).
2. ADR coverage (commits implying decisions vs ADRs created).
3. Convention drift (rules whose code matches dropped to zero).
4. Budget status (file counts + line counts vs budgets in `templates/idempotency.md`).
5. Dead-file detection in `ai/`.
6. Tool-adapter parity (per-adapter contract from Phase 4.8.0).
7. Idempotency markers (`<!-- setup-project:managed -->` discipline).
8. Setup version drift (repo-stamped version vs current command version).
9. Oracle approval + provenance (`_extracted-idioms.md` / `_extracted-codebase.md`: `approved_by:` stamp present + body hash unchanged since approval; `[unconfirmed]` claim count). Warn-only by design; prints the paste-ready stamp command when unapproved.

Output: a markdown table with one row per check + a "Recommended actions" section.

---

## `/scaffold-project`

Full contract: [`commands/scaffold-project.md`](../commands/scaffold-project.md).

Take a refined idea (or a raw prompt) and generate a **working project from scratch**: proposes the stack with rationale, runs the official scaffolders, layers clean architecture + a design system + auth + a dashboard, writes an ADR for every choice, installs the Claude orchestration (`.claude/` + `ai/`), and validates the dev server boots. Phase 4.8 ends by printing `/setup-project --create` for you to type — it is level D, so no command starts it for you.

```
/scaffold-project ai/ideas/20260625-my-idea.md   # from a /refine-prompt new-project spec (preferred)
/scaffold-project "a booking tool for barbers"    # from a raw one-liner (does a mini-refine first)
```

Reads a `new-project`-class spec from `ai/ideas/<YYYYMMDD>-<slug>.md` when present — that spec drives every Phase 2 decision. Pair with `/refine-prompt` first for a deeper input than a sentence.

**Flags**: `--name=<repo-name>` (override the slug derived from the idea) · `--into=<path>` (destination, default `<repo-name>` in `$PWD`) · `--stack=<key>` (skip the stack picker; presets are listed in the command's "Stack presets" section) · `--no-claude-orchestration` (do not print the `/setup-project --create` hand-off) · `--no-prompt` (auto-confirm all three gates — scripted use only; it forces option #1 at the stack picker) · `--dry-run`.

**It refuses a non-empty destination.** There is no overwrite flag. An existing project is `/setup-project --refresh` or `--enhance`, not this.

---

## `/refine-prompt`

Full contract: [`commands/refine-prompt.md`](../commands/refine-prompt.md).

Take any rough idea / one-liner / ticket and produce a **deep, execution-ready prompt** tailored to the detected **task class** — then name the exact command to run it. **Output-only**: it writes the prompt and prints the `Run:` line; it never executes (that is `/do`). Adversarial — forces ≥3 open questions and grounds every referenced idiom in `_extracted-idioms.md` instead of inventing APIs.

**`--interview`** flips that default. Instead of *recording* the unknowns for whoever runs the prompt next, Phase 3.6 **asks you** them in rounds of ≤4 and drafts from your answers, following [`templates/snippets/interview-loop.md`](../templates/snippets/interview-loop.md): read first so nothing already in `_extracted-idioms.md` / `ai/decisions/` is asked, every question names the prompt section its answer changes, and the loop stops when no branch is still `OPEN`. Under the flag the ≥3 floor is lifted — only branches you explicitly deferred remain as open questions, each naming who closes it, and zero is a valid count. It never answers on your behalf: a branch you did not close is `DEFERRED`, never `CLOSED`. `--no-prompt` disables it (there is nobody to ask).

```
/refine-prompt "add a product filter sidebar"     # → frontend-feature → /add-feature
/refine-prompt "the order list crashes on empty"  # → bugfix → /fix-bug
/refine-prompt "is this ready for 50k rps?"        # → audit-multi → /audit --target-rps=50000
/refine-prompt "a booking tool for barbers"        # → new-project → /scaffold-project
/refine-prompt -                                    # read the idea from stdin
/refine-prompt "…" --no-prompt                      # skip the final "Ready to run?" gate (logged)
/refine-prompt "add a refund button" --interview     # ask the unknowns now; draft from the answers
```

**Phase 1 classifies** the task into one of 15 classes (`frontend-feature`, `backend-endpoint`, `module`, `bugfix`, `audit-multi`, `audit-focused`, `optimize`, `refactor`, `align`, `unify-surfaces`, `polish`, `migrate`, `migrate-spot`, `spec`, `new-project`) plus a `generic` fallback. **Phase 2** maps the class to its target command and prompt contract. Every prompt carries a universal core (Objective / Context / Scope IN+OUT / Constraints / testable Acceptance criteria / Open questions) plus class-specific sections (e.g. a frontend prompt adds all four states + a11y + design tokens; a backend prompt adds the request/response/error/auth/idempotency contract). Medium/heavy tasks fan out to parallel specialist sub-agents (Sonnet) + an adversarial reconcile (Opus); light tasks stay single-pass. A final **output-integrity pass** fixes corruption artifacts (doubled punctuation, stray/truncated tokens, duplicated lines), enforces one consistent spelling per identifier, grounds every code snippet in the real file (or marks it `// confirm against <file>`), and harvests buried "verify/likely/if X" hedges into Open questions — so the emitted prompt is clean and unambiguous.

Saves to `ai/prompts/<YYYYMMDD>-<slug>.md` (the `new-project` class saves to `ai/ideas/` so `/scaffold-project` reads it from its expected location). Distinct from `/do` (which routes + executes a raw description) and `/task` (which fetches a tracker ticket and runs it end-to-end).

---

## `/do`

Full contract: [`commands/do.md`](../commands/do.md).

Universal meta-router. Describe what you want in natural language; the agent reads the project's available commands, infers intent + stack, and **dispatches to the right specialized command** (running it, not just naming it). High confidence → runs silently with a one-line preamble; ambiguous → asks one question; no match → halts with the available commands listed.

```
/do enhance the sidebar with cleaner padding   # → /enhance-ui
/do add a refund button to the order detail    # → /add-feature
/do audit security                             # → /security-audit
/do make the orders module consistent          # → asks one question, then /align or /optimize
```

Commands listed name-only (level B) are routed by name — `/do` reads their descriptions from disk. The bare `/add-feature` is always the delivery orchestrator (delivery is applied first); the stack packs' `add-feature` presets install as `add-feature.<stack>`. Any other shared name with per-pack variants resolves through `.claude/_command-variants.md` to the variant for the ask's stack, never to whichever pack installed first. A level-D match is printed for you to type, never run (`/do deploy this to staging` → `Type: /deploy-stage`).

Use when you don't remember the exact command. If you want a prompt artifact to read/edit before running instead of immediate execution, use `/refine-prompt`.

---

## `/task`

`/task <ref>` pulls ONE task from your project-management tool and does it end-to-end. Provider-agnostic — one command for Trello, Jira, Linear, or GitHub Issues.

```
/task https://trello.com/c/aB12cD34   # by URL (provider inferred from host)
/task PROJ-128                          # by key (jira)
/task next                              # top unstarted item assigned to you
/task #57 --no-writeback                # GitHub issue, don't touch labels/comments
```

**What it does** (the command owns the *lifecycle*, and the path a card takes by its size):
1. **Resolve** the provider from the ref (URL host / `jira:`-`linear:`-`trello:`-`gh:` prefix / bare key / the single provider MCP in `.mcp.json` for `next`).
2. **Fetch + normalize** the card/issue to a canonical **TaskSpec** (title, description, acceptance-criteria, subtasks, attachments, status-flow) via that provider's adapter.
3. **Ingest attachments** → `.claude/tasks/<provider>-<key>/`, classified (image→design/repro ref, `.md`/`.pdf`→spec, data→fixtures).
4. **Execute** by the card's path ([`card-paths.md`](../templates/snippets/card-paths.md)): a small or medium feature or bug is built in this session (small: the failing test, the code, one reviewer; medium: a short design, the tests, the code, one round of the panel); a large one, by invoking the routed command with the Skill tool — `/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor` or `/optimize`, the five that keep a run record (a card with no `--to`, no rule change, no `fixLists` origin and no `labelRoutes` match is routed by `/do --route-only` first). The path is computed before the build and again from the real diff at the close: a card that took a lighter one than it earned does not close, and money, permissions, the schema and a tenant's data are never small.
5. **Write back**: move source to In-Progress on start → the how-to-test steps as the one finish comment (the summary, per-AC ✓/✗ and commit/PR go to the person) → move to Review (or Done). Never deletes.

**The chain runs, or the card stops.** A stale install — among others no delivery pack or `plan-critic`, a routed command that predates the run record, a reviewer without its `refract/findings/v1` clause, a `requirements-check.py` older than the current record — stops the card before it is moved. The routed command writes the run record into the card's record folder (`run.json`, `design.md`, `review.md`; [`card-run-record.md`](../templates/snippets/card-run-record.md)): `plan-critic` reads the design before any code above trivial, and `code-reviewer`, `test-reviewer` and the reviewer of every area the diff touches run at every tier. Each reviewer briefed with the card's `run_id` ends with a `refract/findings/v1` object, which `persist-review.sh` (SubagentStop) validates and stamps into `ai/runs/<run_id>/reviews/` in the card's worktree; the baseline settings deny `Write`/`Edit` there. Phase 6 runs a second reader with a fixed prompt, then `requirements-check.py <record folder> --diff=<base> --worktree=<card worktree>`, which holds each stamp to the reviewer's own Claude Code transcript and refuses a missing stage, a design read after the build began, an absent reviewer or a finding with no outcome. `gh pr create` and the move to the review list then pass `card-record-gate.sh`, which runs the record half of that check (`--record-only`) bound to the current session.

**Per-repo, swappable backend.** Each repo declares its provider + creds in its own `.env`; the matching MCP is wired by `scripts/detect-mcp.sh` (gated on those creds). Adding a provider = one adapter block in [`templates/integrations/task-providers.md`](../templates/integrations/task-providers.md) + one `detect-mcp.sh` entry; the command never changes.

**Flags**: `--prompt-only` (fetch + normalize, then print a paste-ready prompt and stop — no execution, no write-back; hand-off mode), `--to=<command>` (dispatch directly to `/<command>` instead of routing via `/do`), `--no-writeback` (don't touch the source), `--review-only` (stop at Review, never auto-Done), `--ask` (this call asks more than the project's `askPolicy`; never less).

**One list only:** `--from=Fixing` (or «من Fixing بس») limits `next`, `--drain` and `refine` to the lists you name, for that call only; `.claude/task-flow.json` is not touched.

**The story of a card:** asked for a card's user story, `/task` studies it door by door and writes its description by [`user-story.md`](../templates/snippets/user-story.md): numbered rules first, then cases with names and numbers, then criteria that each name their rule, read by someone who did not write it. It moves no card and approves nothing.

**Refine mode:** `/task refine` studies every card in the pick lists before any code ([`study-before-build.md`](../templates/snippets/study-before-build.md): the business rules of the area, what exists, a precedent, every place and every action the change applies to, what already exists, counted, conflicts and the card's own gaps), drops every question a second reader finds answered in the files and refuses one that does not say what happens today, an example with numbers and the options with one recommended (`questions-check.py`), has every brief read by someone who did not write it and refuses one that was not, that names a person, or that says nothing of what the tester's own record shows on a card sent back (`task-file.py brief`), checks the requirement list's shape before anything is built (`requirements-check.py --study`, or the project's `studyCheck`), posts only the remaining questions on the cards, moves cards with questions to `waitIn`, and prints one page of every plain brief for the person to answer and approve at once. The card carries only questions, one-line answers and the test steps; the briefs, approvals and gates travel on the project's `task-briefs` branch (`task-briefs.py`), so another machine reads the same plan. A drain builds only cards whose brief is approved with no open question; no card reaches review with an open question.

**Plan, then build, in one file:** before any code, `/task` writes the card's plan into one file in the project (`taskFile` in `.claude/task-flow.json`, default `ai/tasks/<key>.md`): what is asked, what it is a kind of, every question with its answer and date, what changes where (each place found by a search), what does not, the risks, and the steps, each with its check. The plan stage writes only that file (`task-file.py plan-commit` refuses anything else). Each step is ticked when its work is committed (time, commit, proof), so `/task <card>` in a new session says where it stopped and goes on. At the end the file says what happened and what was learned; `task-file.py index` generates a line per task and a lessons page that `/task refine` reads before it asks. `/task plan <ref>` writes the plan and stops for the person to read it ([`task-file.md`](../templates/snippets/task-file.md)).

**Closed against its list, not its own account:** a card with a spec, or one that reaches more than one door or role, gets a `requirements.md` beside its brief ([`study-before-build.md`](../templates/snippets/study-before-build.md) § 6; the default shape is `.claude/templates/card/requirements.md`). Every numbered line is ticked `built` (`file:line` + the test), `question` with its answer, or `skipped` with the role that approved it. Its `Actions` table crosses every action on the record with every kind of record — name them once as `actions` and `recordKinds` in `.claude/task-flow.json` and the check refuses a table that forgets one, unless a `Left out:` / `Kinds not touched:` line gives the reason. `Gaps` lists what the card left open, each with our proposal and `decided`, `answered` or `asked — Q<n>` (an asked gap keeps the card open until its answer is written); `What already exists` counts the live records the rule meets and says what happens to each. `requirements-check.py` closes the card (a project's own `closureCheck` takes over only the list half), then `task-file.py record` copies Actions, Gaps and What already exists into the task file, so the record is committed with the code; `task-file.py check --stage=close --record` refuses a file without it, and a card that came back whose open pull request was not read again. A change with no card keeps the same three sections in a small task file (`.claude/templates/card/record.md`, checked with `--change-record`).

**When it asks you — `askPolicy`:** one setting in `.claude/task-flow.json` decides when `/task` and every command it routes to stop for the person ([`ask-policy.md`](../templates/snippets/ask-policy.md)): `technical` (`decide` from the project's rules and best practice, or `ask`), `business` (`ask`, or `decide-and-report`), `plan` (`approve`: the brief waits for your OK; `no`: a brief with no open question is built), `midRun` (`park`: a question met during the build holds only its piece and the rest is built; `ask`: asked in the session) `tierGates` (`human`, the default: `/add-feature` T3's H1 and H2 wait for a person; `brief`: the approved brief and plan-critic stand in, listed as one `gate` decision — H3 and H4 stay human under both) and `report` (`end`: one list of every decision the run made on its own, each to approve or send back, written to the task file's `## Decisions` and the record folder's `decisions.md` by `task-file.py report`). Every question comes in one batch at the start; deleting data, production, money moved, a live migration and a one-way door are asked under any policy. `task-file.py check --stage=close --record=<folder>` refuses to close a card under `report: end` while a question the run answered itself, or a finding closed `decided`, is off the list. No setting keeps the old behaviour; `planApproval` still reads as `plan`; `task-file.py policy` prints the one in force, and "ask me" anywhere in a request asks more for that run only.

**One session per card:** a call that builds more than one card (`next --drain`, several refs, the batch `/task refine` prepared) opens a session for each by itself: this session studies every card and asks once, opens a full background session per card (two at a time unless `sessions` in `.claude/task-flow.json` says otherwise), says which one waits for the person and how to open it, checks each result and reports once. A single ref is built in the session you type it in. To build the batch in this session instead, one card after another, say `--here` for one call, or set `"sessionPerCard": false` in `.claude/task-flow.json` (`--sessions` then asks for sessions in one call). On a machine without `claude --bg` the cards are built here, and the run's first line says so.

**What you settle before production:** a change that moves a saved figure, refuses something that was accepted, or leaves a door half-made is a note in the task file's `## Before production`: what happens, an example in numbers, how many it reaches, our proposal, and your answer (`open`, `go: …`, `hold: …`, `fixed: …`). It is written the moment it is found and asked in the finish report. `task-file.py check --stage=close` refuses a file with no such section or a note with no number, count or proposal; an open note lets the card close and stops the production release (`--stage=release`, which `/release` runs).

**Add mode:** `/task add <source>` turns a plan, spec, audit report or `/walk-scenarios` sheet into new cards — one per item, each with a `## Acceptance Criteria` section, the board's own labels and a source line, duplicates skipped — in `task-flow.json`'s `addTo` list, never a pick list. One confirmation; `--yes` skips it.

**Status mode:** `/task status [--since=7d]` reads the board, the PRs, CI and the deploys for the window — cards moved and stuck, PRs merged and failing, red branches, deploys and reverts — computes lead time, deploy count, change failure and time to restore from those records (never estimated), and ranks the risks. Read-only; written to `ops-local/status/<date>.md`.

See [`commands/task.md`](../commands/task.md).

---

## `/merge-to`

`/merge-to <target> [<PRs>]` merges open PRs into an integration branch (`staging`) or the release
branch (`main`) when **you** decide to, and checks what they break **together** first. Each PR
passed its own tests; a defect that exists only in the combination has no test that could fail.

```
/merge-to staging #41 44              # by number, no question
/merge-to staging the PRs you opened  # in words: the list is shown and confirmed once
/merge-to main                        # staging → main as one merge
/merge-to staging all --dry-run       # everything it would do, nothing pushed or merged
```

**What it does:** orders the PRs by migration name (renaming an incoming migration that would
sort before one the target holds); resolves conflicts on a `merge/<branch>-into-<target>` branch,
file by file, regenerating generated files; runs the tests the incoming diff reaches on the
combined tree; runs the testing pack's `coverage-gap` over the incoming diff; reviews every
earlier PR on the target that touched the same code, reporting only findings with a concrete
scenario; merges in order; reports. The target branch is the memory, so merges days apart see
each other.

**Level D** (`disable-model-invocation: true`): `/do` and `/task` print it, never run it. It never
deploys and never runs the full suite — those stay your word.

See [`commands/merge-to.md`](../commands/merge-to.md).

---

## `/delegate`

Full contract: [`commands/delegate.md`](../commands/delegate.md). Relay: [`scripts/delegate-relay.sh`](../scripts/delegate-relay.sh).

`/delegate <task>` hands ONE bounded coding task to a **different** AI coding CLI running as a separate
process against this working tree, waits, and gives you the diff. **The other CLI types; you review, gate,
and commit.** Everything else in this repo *configures* other tools — [`templates/tool-adapters/`](../templates/tool-adapters/) translates
artifacts into 12 tools' native formats. `/delegate` is the only command that **uses** one.

```
/delegate "port the retry helper to the new client" --to=codex --gate="npm test"
/delegate "review src/auth/ for token-lifetime bugs" --to=cursor-agent --read-only
/delegate .claude/plans/optimize-orders-20260820-1431.md --to=aider   # a --plan file is a valid task
/delegate "implement the refund endpoint" --to=claude --model=sonnet --gate="npm test"
/delegate "implement the refund endpoint" --to=kimi --gate="npm test" --max-rounds=3
```

**The cheap-implementer loop.** `claude` is itself an entry in the implementer matrix, so
`--to=claude --model=sonnet` runs the implementation as a **separate process on a cheaper model** while
this Opus session writes the brief and reviews the diff. That is a different trade from Claude Code's
`opusplan` alias, which switches models *inside* the conversation: there, everything Sonnet writes stays
in the shared context that Opus later re-reads. Here the implementer never sees the conversation at all
and only the diff comes back — a cleaner context, not just a cheaper token.

**`--max-rounds=<N>`** bounds an APPROVED/FIX rework loop on top of the single dispatch (default `1` =
unchanged behaviour). The loop is agent-side because deciding FIX means reading the diff, which the relay
cannot do. It takes **two shapes depending on the implementer**: the five CLIs whose resume the relay has
wired (`claude`, `codex`, `cursor-agent`, `gemini`, `copilot`) continue via `--session=`, so a fix brief is
a delta; on `opencode`, `aider`, `cline`, `kimi` and `qwen` a fix round is a **fresh process** and the brief
must be self-contained. Four of that second group do expose a resume of their own (measured 2026-08-26;
`opencode` and `aider` off their installed `--help`, `kimi` and `qwen` off vendor docs, while `cline`'s is
a known open bug under the `--json` the relay uses) — but the relay has not wired any of them, so
`--session=` still reaches them as nothing. Never pass it there: a guessed resume flag produces a silent
fresh run wearing the shape of a continuation, and the fix brief then addresses a context that was never
loaded. The loop halts early on no progress (an empty diff, or
the same finding surviving two rounds), because that is a defective brief rather than a stubborn
implementer, and it never commits on any round.

**Four invariants** (adopted from `amElnagdy/delegate-skills`, MIT):

1. A separate CLI edits a **real working tree, and the diff is the deliverable** — not an API wrapper,
   not a sub-agent inside this session.
2. **The relay never commits.** Committing belongs to the reviewer. The relay's own git calls go through
   a read-only subcommand allowlist, and the implementer meets a PATH-shimmed `git` that refuses the
   history-writing subcommands — a *speed bump, not a boundary*, and documented as such.
3. **The implementer's report is a claim.** Re-run every gate yourself before repeating any of its numbers.
4. **Whatever a CLI cannot enforce is said plainly** — see the tri-state below.

**Read-only is tri-state, on purpose.** Two independent fields, because "did we ask", "can this CLI
enforce it" and "did anything change" are three different questions:

- `readOnly.enforcement` ∈ `not-requested` · `enforced` (the CLI documents a native read-only/plan mode
  **and** its installed `--help` still advertises the flag) · `unverified` (version drift or a wrapper —
  the run is refused unless you pass `--accept-unenforced`) · `unenforceable` (the CLI documents no
  read-only mode at all; today `kimi`).
- `readOnly.violation` ∈ `true` (the tree moved) · `false` (complete fingerprint, empty delta) · `null`
  (not applicable, or coverage was incomplete — never rounded up to `false`).

`false` covers **git-visible paths inside the repo only**. Ignored files, `$HOME` writes, network calls
and perfectly-reverted edits are outside the claim. `touchedFiles` and the diff are what you review against.

**Implementers are detected, not assumed** — `delegate-relay.sh --list` runs `command -v` over `claude`,
`codex`, `cursor-agent`, `opencode`, `aider`, `cline`, `gemini`, `kimi`, `qwen`, `copilot` and prints what
is actually installed. A configured adapter is not an installed CLI. (`continue` and `windsurf` have
adapters but no headless CLI, so they cannot be implementers.)

**The relay** (`scripts/delegate-relay.sh`, bash, no dependencies beyond git) preflights a clean-or-declared
git state and the target binary, composes a bounded brief with a non-removable no-commit clause, watchdogs
the run, kills the process tree on timeout, captures `delegate.diff`, and emits `result.json`
(contract `delegate-relay.result.v1`: `status`, `exitCode`, `signal`, `touchedFiles`, `readOnly`, `git.headMoved`,
`git.diffBase`, `git.commitsAhead`, `git.commits`, `sessionId`, `violations`, plus `"committed": false` — which states
that *the relay* did not commit, never that nothing did; `git.headMoved` answers that). The diff and `touchedFiles`
are taken against the PRE-RUN HEAD, not HEAD — an implementer that commits moves HEAD onto its own work, and
`git diff HEAD` would then return an empty diff that reads exactly like a harmless no-op. Exit codes: `0` ok ·
`1` implementer failed/timed out/moved HEAD · `2` usage · `3` CLI missing · `4` git preflight · `5` read-only
refused · `6` self-target refused (the relay's own repo; `--allow-self` overrides) · `9` internal guard tripped
(a non-read-only `git` subcommand was attempted). `--list` is safe anywhere;
so is `--dry-run`, which composes the brief into a temp directory rather than the target repo unless you name
an `--out=` yourself.

**Gates that matter**: HEAD unchanged after the run (if it moved, the run failed regardless of the diff);
every `--gate=` command re-run *by you*; the whole diff read against the brief, tests-touched-first.

**Flags**: `--to=<cli>`, `--read-only`, `--gate=<cmd>` (repeatable), `--model=<id>` (**required for
`opencode`**, optional elsewhere), `--session=<id>` (resume with a delta brief where the CLI exposes an
id), `--files=<globs>`, `--allow-dirty`, `--timeout=<dur>`, `--dry-run`, and the universal `--plan`
(writes the brief to `.claude/plans/` and exits before any CLI is launched — the brief *is* the plan
artifact). The relay's own vocabulary differs at two points: `--to=` is `--implementer=` there, and
`--plan` never reaches it. The relay additionally takes flags this surface does not re-expose —
`--accept-unenforced`, `--allow-self`, `--repo=`, `--out=`, `--brief=`, `--no-commit-shim`, `--quiet`, `--list`;
`delegate-relay.sh --help` is the authority on those.

**Not** `scripts/parallel-fan-out.sh`: that fans N workers of the *same* tool out over `ai/<pack>/ledger.md`
rows. `/delegate` is one task, one process, one diff, one reviewer. **Not** `/setup-project-adapters`,
which wires a tool up rather than dispatching to it.

---

## `/learn-from-task`

Phase 6 manual entry. Promote concrete learnings from the just-finished task into the persistent knowledge layer.

```
/learn-from-task
```

Outputs (zero, one, or more):

| Target                                  | Trigger                                            |
|-----------------------------------------|----------------------------------------------------|
| `ai/decisions/<NNNN>-<slug>.md`         | Architectural decision (append-only ADR)           |
| `ai/conventions.md` (managed section)   | New convention with ≥2 supporting examples         |
| `ai/patterns/<name>.md`                 | Reusable pattern across modules                    |
| `ai/_baseline/failures/<NNNN>-<slug>.md` | Approach that did NOT work (don't-retry catalog)  |
| `ai/dynamic/learnings.md` (append)      | Lower-confidence note; not yet promoted            |

**Persistence pyramid:** raw → conventions → ADRs / failures. The command writes to `ai/dynamic/` first; only on the 3rd similar observation does the curator agent promote to formal.

Recurring counterpart: `knowledge-curator` agent (auto-invoked via post-task hook + weekly cron via `/schedule`).

---

## `/eval`

The **measurement half** of the learning loop. `/learn-from-task` captures a lesson and the curator promotes it into a rule / convention / pattern — but nothing checks the rule actually works. `/eval` is that check: it replays saved **eval cases** against the AI *as configured by the current knowledge base*, scores each, and records a dated scorecard. The exam to `/learn-from-task`'s note-taking.

```
/eval                     # run every case, score, write a scorecard run
/eval --case <slug>       # run one case (fast iterate)
/eval --coverage          # read-only: % of promoted knowledge guarded, + stale / toothless cases
/eval --seed [kind]       # turn unguarded rules/conventions/failures into case stubs to fill in
```

A **case** (`ai/evals/cases/<slug>.md`) is a scenario + an answer key + a `guards:` link to the promoted knowledge it protects:

| Part | Role |
|------|------|
| `## Scenario` | the self-contained prompt handed to the AI under test |
| `## Answer key` | checkable `MUST include` / `MUST NOT` assertions (a vague key = TOOTHLESS = no coverage) |
| `guards:` (frontmatter) | which `.claude/rules/*` / `ai/conventions.md` entry / `ai/patterns/*` this case protects — the coverage unit |

**Five detectors:** UNGUARDED (promoted knowledge with no case), REGRESS (case dropped PASS→FAIL vs the previous run), STALE (case guards a unit that no longer exists), TOOTHLESS (unscoreable key), UNCOVERED-FAILURE (a `failures/_index.md` or repeated-correction with no guarding case).

**Recorded outcome:** every run appends one block to `ai/evals/_scorecard.md` (append-only regression history); every FAIL/REGRESS also appends a `RAW` note to `ai/dynamic/learnings.md` — the loop close, picked up by `knowledge-curator` on the normal promotion path. `/eval` is a third *writer* of the `learnings.md` sink (see [`templates/snippets/learning-sink.md`](../templates/snippets/learning-sink.md)); it never promotes anything itself.

**Auto vs manual:** manual by default — **no auto-hook, no cron** in the baseline (same honesty contract as `/learn-from-task`). Wire it into a `Stop` hook (run after a task) or CI (fail on coverage/pass-rate drop) yourself, *after* you trust the scores. See `ai/evals/README.md` for the wiring note.

Ships with the learning pack (always-on). See [`templates/packs/learning/commands/eval.md`](../templates/packs/learning/commands/eval.md).

---

## `/recall`

The **read half** of the learning loop. `/learn-from-task` writes the `ai/dynamic/` sinks and `knowledge-curator` promotes them into the formal layer — but until now the only ways back in were `session-start.sh`'s `tail -10` and grepping by hand. `ai/failures/_index.md`, whose entire value lands at the moment someone is about to retry a failed approach, was effectively write-only. `/recall` adds **retrieval and nothing else**: no new sink, no new file format, no second place to write.

```
/recall "cart cache key tenant"                  # top 8 pointers, ranked
/recall "why is checkout slow" --limit=3         # default 8, hard cap 25
/recall "payment retry" --kind=memory-failure    # only the don't-retry catalog
/recall "repository layer" --owner=feedback-learned
/recall "webhook" --format=paths                 # bare path:line, pipe into a Read
```

**Every result is an address, not an answer.** Read the cited `path:line` before acting on it — the command returns ranked pointers and never paraphrases what it found.

It runs the *same* engine as the pack corpus search: `scripts/pack-search.py --catalog=memory` swaps in `scripts/gen-memory-catalog.py` as the row producer, and the tokenizer, BM25 (`k1=1.5`, `b=0.75`), field weights, synonym expansion, filters, and hard cap are shared code. There is no second index and no second ranking model to keep in step. The index itself is a derived, gitignored cache at `.claude/_memory-index.json`, fingerprinted on each source file's size + mtime and rebuilt on mismatch — so `ai/` stays the single source of truth and no drift surface is added.

`--since` is applied **agent-side** over the returned rows (the engine has no date filter), so raise `--limit` when you use it or a date filter over 8 rows can legitimately return zero. On a project that has never run `/learn-from-task` the empty index says so plainly — it does not fall back to another corpus and it does not invent a row.

Ships with the learning pack (always-on). See [`templates/packs/learning/commands/recall.md`](../templates/packs/learning/commands/recall.md).

---

## Generated commands (in target repo)

When tracks are selected, these commands ship INTO the target repo's `.claude/commands/`. They follow the canonical 7-phase template (Hard Rule A24).

### Baseline (every repo)

Installed by the repo-baseline regardless of track — the universal per-project surface.

| Command           | Purpose                                                                            |
|-------------------|------------------------------------------------------------------------------------|
| `/fix-bug`        | Universal reproduce → failing-test → fix → verify workflow. `--plan` handoff; `--fast` emergency-hotfix mode (branch from prod, ≤50-line change, `[HOTFIX]` PR + mandatory follow-up). |
| `/ship`           | Package the working tree into a reviewed PR: stage → commit → push → PR, confirm-gated, with a never-stage guard (secrets / build output / lock churn) and `--cleanup` for `[gone]` branches. Distinct from `/pre-commit` (a review gate that never authors). |
| `/catchup`        | Reseat context after `/clear`: read mode reconstructs branch state (handoff note + git + `ai/status.md`); `handoff` mode writes the gitignored `.claude/HANDOFF.md` note. Read-only by default. |
| `/execute-plan`   | Implement a saved `--plan` file (Steps + Outputs + Constraints + Verification); auto-invokes `/verify-plan`. |
| `/verify-plan`    | Audit an implementation against its plan; halts on drift. |

### Delivery track (always-on, applied first)

| Command           | Purpose                                                                            |
|-------------------|------------------------------------------------------------------------------------|
| `/add-feature`    | Build a feature as a run, any stack: risk tier chosen by `risk-tier.py` before code (T0 direct edit … T3 full chain with H1–H4), typed artifacts in `ai/runs/<run-id>/` (requirements, design, locked `acceptance.json`, plan), one writer at a time, one parallel fan-out of read-only lenses, and COMPLETE only from the verifier's `verdict.json`. Lanes `--lane=backend,frontend,mobile`; `--yes` lets `@plan-critic` stand in for H2 at T1/T2. |

### Backend track

| Command           | Purpose                                                                            |
|-------------------|------------------------------------------------------------------------------------|
| `/add-endpoint`   | New endpoint on existing module. Full chain: DTO + use-case + controller + tests.  |
| `/add-module`     | New module with entity, repository, service, endpoints.                            |
| `/add-feature`    | Lane preset (`add-feature.backend`): hands the ask to the delivery `/add-feature` with `--lane=backend`. The backend procedure (prior-art, sibling-shape, new-dependency gates, signal → binding-constraint tables, review tables, spec conformance) lives in the delivery pack's `lane-backend` skill. |
| `/fix-bug`        | Structured bug-fix workflow (failing-test-first + similar-bugs ledger, with every place of the thing walked at every tier, Trivial included; gates new dependencies — a fix that grows the dep tree halts for review). |
| `/endpoint-test`  | Generate + run an endpoint test against a running server.                          |
| `/log-tail`       | Tail logs filtered by request-id / tenant.                                          |
| `/trace-flow`     | Trace a request from controller → service → repository → DB.                       |
| `/analyze-module` | Audit a module's shape vs conventions.                                              |
| `/backend-audit` | Read-only backend audit: six detectors, wiring map, verdict. |
| `/backend-fix` | Close /backend-audit findings failing-first, real bootstrap. |

### Frontend track

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/add-page`            | New route + page component.                                                      |
| `/add-component`       | New reusable component.                                                          |
| `/add-crud-page`       | Full CRUD UI (list + detail + form).                                              |
| `/i18n-audit`          | i18n audit: preset of `/frontend-audit --classes=i18n`.                          |
| `/a11y-audit`          | WCAG 2.2 AA audit: preset of `/frontend-audit --classes=a11y`.                   |
| `/setup-storybook`     | Install Storybook + the MCP addon and write a story per shared component; on a repo that has it, write stories only for components added since. Verified by the full unit suite, the story run in Chromium and a live MCP probe. |
| `/add-feature`         | Lane preset (`add-feature.frontend`): hands the ask to the delivery `/add-feature` with `--lane=frontend`. The frontend procedure (intent, prior-art and data-sensitivity gates, UI design slice, nav-speed / SEO / a11y / i18n validation) lives in the delivery pack's `lane-frontend` skill. |
| `/frontend-audit` | Read-only frontend audit: a11y, states, render, data, routing, i18n, perf; class ledger and verdict. |
| `/frontend-fix` | Close /frontend-audit findings, failing-first, fixed at the component. |

**Frontend skills (agent invokes when relevant):**
- `visual-check` — Playwright screenshot at the route under change.
- `component-playground` — mount component in isolated route with prop controls.
- `verify-with-playwright` — full Playwright run.
- `dev-server-start` — start the dev server with proper env.
- `bundle-analyze` — brotli bytes per route against `THR-WEB-BUNDLE` (or the project's budget): heavy chunk + anchoring import, duplicates, unused code, legacy polyfills, dev-only code.
- `lighthouse-ci` — Lighthouse CI on the production build, 5-run median (`THR-LHCI`); lab only, no INP.
- `a11y-code-scan` — static WCAG 2.2 AA detector over UI source: a11y lint lanes per stack plus greps for 14 classes, each proved at a route-state.
- `a11y-scan` — rendered WCAG 2.2 AA detector: axe per route × state × theme, plus keyboard, focus, reflow and target-size probes; its baseline diff is gate G9 (`THR-A11Y.axe_gate`).
- `render-correctness-scan` — render bugs: compiler rule breaks, effects with no cleanup (SPA memory growth), index keys, lost reactivity, controlled-input flips.
- `ssr-audit` — SSR correctness: hydration mismatch, browser globals on the server, client-boundary leaks, double fetch, cross-request state; plus RSC client-boundary cost.
- `client-data-scan` — client data-flow bugs: waterfalls, request races, stale cache after writes, no optimistic rollback, polling.
- `routing-scan` — routing bugs: `onClick` navigation, URL state not synced, unvalidated params, soft 404, redirect loops, nav races.
- `i18n-scan` — hard-coded copy, catalog parity, plurals, formats, RTL, `lang`/`dir`, bidi; the detector `/i18n-audit` runs.
- `critical-path-scan` — render-blocking head tags, critical-path third parties, late-inserted layout shift.
- `streaming-ssr` — fast-SSR streaming-boundary scanner (stream the shell, cut TTFB).
- `navigation-speed` — page-to-page nav audit: prefetch / Speculation Rules / bfcache / instant-loading / View Transitions.
- `lcp-audit` — LCP-resource priority-hint scanner (fetchpriority / preload / preconnect / lazy-hero).
- `image-optimization` — image-delivery scanner: AVIF/WebP format, responsive srcset/sizes, width/height (CLS), below-fold lazy, framework image-component adoption, oversized sources. (Owns format/dimensions/loading; LCP priority stays with `lcp-audit`.)
- `font-optimization` — web-font scanner: font-display (FOIT), critical-font preload, self-host remote Google Fonts, size-adjust fallback (swap-CLS), unicode-range subset, variable-font, woff2-first.
- `seo-audit` — technical-SEO scanner: title/description, canonical, Open Graph/Twitter, JSON-LD structured data, noindex/robots/sitemap, i18n hreflang, CSR-only crawlability. Paired with the `@technical-seo` agent; mirrors the project's own metadata primitive.
- `web-vitals-field` — *(performance pack)* field CWV with attribution: the only path to citing real INP / LCP to an element.

### UI-UX track

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/design-review`       | Read-only audit: cite-or-halt findings on UX, design-system, a11y, and **composite-surface completeness** (a data-table / dashboard graded against the built-in table-stakes catalog — toolbar/search/filter/bulk/export/sticky-header, metric-tile+widget hierarchy — via `ui-design-sweep § normalize-surface`, scale-gated). |
| `/enhance-ui <description>` | **Single-area enhancement (DRY-aware)**. Phase 1.5 picks scope tier: **token** / **wrapper-variant** / **wrapper-extract** / **leaf-local** so the same button is not styled twice on two pages. Cleanup is `/align-recheck` on the target (an exact-token literal AL-05, a raw primitive or native element where the wrapper exists AL-11/AL-12, a dropped wrapper prop or gate AL-15/AL-28); the same styles repeated across leaves with no wrapper yet is the `wrapper-extract` tier, not an align class. Intent-gates "redesign / rethink / re-theme / new visual language" → `/redesign`·`/art-direct` (it preserves structure + language, never introduces a new one). Flags: `--scope`, `--auto-extract`, `--dry-detect`. Then `design-iterate` (`$SCOPE_TIER`, consumer-route screenshots) → re-enforce; unrendered consumers report `SKIPPED`, run ends with a `Not validated / Risks / Revert` footer. |
| `/design-first <scope>` | **The design-first front door** (v1.28+) — one command for "I want a design to look at", for anyone who does not already hold the twelve-command ui-ux map. Writes **nothing**: not code, not artboards, not tokens. Its whole substance is one question and one test, which look alike and are opposite in kind. The **question** (`$SOURCE` — does this surface stay inside our design system, or leave it) is a *permission* only the product owner holds; it is always asked, and inferring it for an in-repo surface HALTs. The **test** (is the fault this page's composition or the app's visual language) is a *diagnosis* earned from a render and a token source; it is always run and never asked. Seven routing rows, every one ending on a canvas: composition → `/redesign --canvas`, language → `/art-direct --canvas`, no code yet → `design-canvas`, an external reference → `/clone-design`, "show me what's out there" → `design-system-catalog.md`, invent it → `/art-direct --reimagine --canvas`, and an ask to **impress** ("premium", "award-level", "make it beautiful", «فخم») → `/art-direct --studio`, whatever the test says (v1.34+). Deliberately **not** named `/design` — Claude Code ships its own bundled `design` skill. Flags: `--source=`, `--no-canvas`, `--plan`. |
| `/redesign <description-or-path>` | **From-scratch page/flow rework** (v1.3+) — rethinks layout + IA + UX (NOT a restyle), rebuilds inside the app's existing design system (same tokens / components / spacing-type scale / locale + RTL). **Method-driven for design quality**: an 11-lens best-practice rubric (IA / hierarchy / rhythm / cognitive-load / states / consistency / a11y-by-design / mobile-first / locale-RTL / motion / micro-copy) that the run **diagnoses** the current page against, **designs** the proposal to satisfy, **self-critiques** before the gate, and **scores** the rendered result against (must measurably beat the diagnosis). **Mandatory approval gate**: presents a structured proposal (diagnosis → screen's job → direction → layout/IA → component map → state inventory → responsive → a11y/RTL → parity map → risks; driven by `ux-reviewer`) and writes no code until the user approves. Composes `design-system-architect` (extraction + conformance), `ui-design-sweep` closure verbs, optional post-approval `design-iterate` variants. Renders the rebuilt surface (Playwright) to earn its RTL / a11y / responsive checkmarks. Sibling to `/enhance-ui` + `/polish` (which preserve structure); routes "new visual identity" → `/art-direct` (upstream). Flags: `--direction`, `--yes` (unattended variant step — does NOT skip the approval gate), `--max-refine=<n>`, `--plan`. Frontend / mobile only. **Canvas gate (v1.27+)**: `--canvas` draws the Phase-4 proposal as artboards (via `design-canvas`) so the gate is answered against a picture of the states rather than prose; `--from-canvas=<path>` takes an already-approved canvas as the spec and skips re-deriving the layout — its Phase 4.5 still checks provenance (an `independent` canvas is refused, not adapted), scope match, and encodability against the system as it stands now, and still owes the diagnosis and parity map a picture cannot state. |
| `/art-direct <scope>` | **Set + INVENT the visual direction** (v1.5+) — the one command UPSTREAM of `/redesign`: it DECIDES and invents the visual language (concept, original layouts/shapes/type/colour/motion, signature moments) from the product's GOALS, instead of enforcing or refining the existing one. Driven by the `creative-director` agent. **Two modes**: `--evolve` (default — push the existing language further, on-brand) / `--reimagine` (greenfield from goals; existing system is input, not constraint). Diagnoses the current design with a cited point-of-view (15-label redline vocabulary), generates **three mechanically-distinct directions** (logo-swap + color-ramp-swap + ≥2-structural-axes divergence checks), renders candidates (`design-iterate`) + scores them on an 11-lens Direction rubric, then **ONE approval gate** — and on approval it **BUILDS** the chosen direction, auto-running `design-system-architect` (codify tokens) → `/redesign` (rebuild pages) → `/polish` (finish), bounded by `<scope>`. `--yes` skips the gate (design → build, no stop); `--plan` stops at the design (no build). Originality is the ceiling; the usability floor (computed-AA / 320px / RTL / reduced-motion / perf) is delegated to `ux-reviewer` and never re-audited. Flags: `--evolve`, `--reimagine`, `--yes`, `--direction`, `--surfaces=<n>`, `--render`/`--no-render`, `--plan`. Frontend / mobile only. **Canvas gate (v1.27+)**: `--canvas` shows the three directions as low-fi artboards instead of three paragraphs — deliberately wireframe, because structure is what is being chosen and a hi-fi render invites picking on paint, the one axis the divergence check excludes. **Studio lane (v1.34+)**: `--studio` is for asks to impress ("premium", "award-level", "make it beautiful", "like a top studio", «أبهرني», «فخم»). It replaces three shallow directions with ONE concept taken deep, in six steps. Each step writes an artefact and HALTs if it is missing: strategy brief (from assumptions when the owner cannot answer), reference study (≥ 12 dated sites → a 10-rule craft bar), concept + moodboard (signature moment, typography with character with Arabic first-class, one-shoot photo grade, motion with a reduced-motion form), guardrails as guardrails (LCP / CLS / weight, axe 0, AA, no horizontal scroll 360–1920, CMS-ready content, no-JS copy), an **independent critic loop**, and owner notes. The critic is a fresh `Task` sub-agent that sees only the brief, screenshots, scroll sequences and 1:1 crops. It scores Design / Creativity / Usability / Content and answers yes / no to "impress the target executive?" and "top studio?". It exits when all four are ≥ 8 and both answers are yes, after at most 3 rounds. Below the bar is reported as below the bar. Procedure + craft pitfalls: `references/studio-process.md`. Measured case: three directions at 24–25/26 on `design-score` were rejected; the studio loop went 7/7/6/7 → 8/8/7/7.5. |
| `/add-theme-variant <name>` | **ADD a new theme to a multi-theme app** (v1.17+) — creates a NEW `themes/<name>/` slot ONLY; **never** edits an existing theme or the shared (cross-theme) layer. Four gated aspects: **Additive** (`git diff` proves only new-slot paths changed), **Architecture** (slot parallels the default, resolution wired — glob/whitelist/resolver detected — SSR-safe, RTL-correct), **Parity** (item-by-item manifest diff vs the default theme: components + icons + states + layouts + **framework-library controls + charts**; counts must match; a miss falls back to the default theme = invisible bug), **Performance** (the project's perf conventions + a perf-check gate on the new theme's key routes), plus a **Visual** gate that renders the new theme and runs an **adversarial per-component audit** (separate critic, each component below-bar until justified from the screenshot) — framework-library controls (the filter/control bar) need explicit `:deep()` overrides and charts need a config re-theme; neither inherits the token layer, so a default-styled control/chart is a Parity FAILURE, not `present ✓` (verified from the render; shared-only cases surface as an architecture LIMIT, never a shared-layer edit). Design modes — **default / `--skin` = RE-SKIN** (mirror the base's layout + components, retune tokens; same look-direction, new palette — will NOT look genuinely new) vs **`--reimagine` = the only NEW-LOOK mode** (routes to `/art-direct` to invent a language AND re-composes each surface via `/redesign` — new layout, added section types; inherits the **beats-the-old + re-composition + named-loud-move HARD gates**, so a variant that renders ~identical to the base HALTs instead of shipping). Parity is FEATURE parity (no base capability dropped), NOT layout parity — reimagine may re-compose + add sections. The Frame step recommends `--reimagine` when the ask is a new/bold look but the flag wasn't passed. Executed by `theme-specialist`. **Multi-theme architectures only** — single-theme projects HALT → `/art-direct` / `/redesign`. Frontend / mobile only. |
| `/clone-design <url-or-image> [<out-dir>]` | **Clone an EXTERNAL design reference** (v1.18+) — a live URL or a screenshot → a self-contained folder of framework-neutral HTML/CSS: every page **template** + a reusable **section library**, styled to a design-token system **extracted** from the reference (color roles clustered from computed colors, detected type scale, spacing base unit, radii/elevation/breakpoints), then **verified** by rendering each built page and perceptually diffing it against the reference until it clears a fidelity bar. The one ui-ux command whose source of truth is **outside the repo** (fidelity measured from pixels, not taste) and the one that runs with **no existing project** (Stage 1 is stack-agnostic — plain HTML/CSS into a folder, no framework/idioms required). Ingest: URL → Playwright (measured signal) / image → vision (inferred). **Two stages** — Stage 1 (capture → build → verify) is the whole command; Stage 2 adoption is a delegated `--adopt` follow-through (`=tokens` → `/add-theme-variant` · `=pages` → `/redesign` · `=theme:<platform>` → emit platform templates · `=project` → scaffold). Four gates: **Capture** (a blocked bot-wall/login/blank-shell HALTs), **Fidelity** (HARD — per-page pixel diff + color ΔE/type/spacing/layout, loops to `--max-refine`, below-bar = INCOMPLETE not faked), **Self-contained** (pages open offline), **Brand-safety** (HARD — reproduce the design *language*, placeholder the brand *identity*: logo/name/copy/photography → placeholders; never a deceptive counterfeit). Flags: `--pages=`, `--all-routes`, `--sections-only`, `--fidelity=`, `--max-refine=`, `--adopt=`, `--plan`. Sibling to `/art-direct` (which invents a language with no external reference). |
| `/grab-site <url> [<out-dir>]` | **Faithfully MIRROR a live website** (v1.19+) — real HTML + real CSS + real images + real fonts, one page per **template family** (home/collection/product/cart/search/page/article, auto-discovered from the homepage or an explicit `--pages` list), every remote reference rewritten to a local path so the folder **opens offline and looks like the original**. This is a **GRAB** (reproduce the real design as-is) — the deliberate opposite of `/clone-design`, which extracts a brand-neutral design *system* and *placeholders* the brand (that placeholdering is why pointing `/clone-design` at a real storefront yields a grey wireframe, not the site). Executes a **bundled stdlib-Python mirror script** (no pip/wget/httrack — only `python3`): fetch with a real UA → auto-discover template pages → download each page's CSS (recursing `@import` + `url()` for fonts/bg) + `img` src/data-src/srcset + `background-image` → rewrite all refs local + copy lazy `data-src` into `src` so images show without JS. Four gates: **Capture** (non-200/bot-wall HALTs), **Asset-localization** (real CSS + `<img src>` images must resolve local), **Offline-open** (pages render standalone; residual remote variants reported), **Template-coverage** (one per discovered family). **Honest limits**: JS interactions (sliders/cart/live-search) aren't live — a faithful *visual* copy; and it carries the source's real content, so swap your own brand/products in before shipping (not for passing a site off as its owner). Stack-agnostic + project-optional. Flags: `--pages=`, `--max-assets=`, `--plan`. Sibling to `/clone-design`. |
| `/ui-audit [<scope>]` | **The design team in one command** (v1.30+) — the visual sibling of `/audit`, and the pack's only fully autonomous run. Scans every route from a **real browser**, cross-axis ranks every finding by `user-impact × blast-radius × fix-cost`, **decides the design direction itself**, then executes four tiers to completion: **V0** foundation (tokens + shared wrappers — one fix, every consumer), **V1** correctness of experience (contrast, focus, tap targets, empty/loading/error states), **V2** composition (`/redesign` per surface that failed the language-or-composition test), **V3** finish (hierarchy, type scale, rhythm, density, iconography, motion). It adds no detector of its own — it drives `/ui-crawl`, `/ui-sweep`'s 8 detectors, `creative-director`'s 11-lens Direction rubric and `ui-design-sweep`'s closed 19 verbs. **The autonomy is the feature**: every gate its siblings hold for a human is resolved by a named mechanism (the variant pick becomes the rubric; the `/redesign` approval becomes one revertable commit per surface; the `$SOURCE` question is always `system`). **Five HALTs, and only five** — a blocked render, no token source, a dirty tree or red CI, a fix that re-detects after being applied, or `--reimagine` on a multi-theme app. Never scores a route it did not render and never reports a fix it did not re-render. Writes `ai/ui-audit/{plan,progress}.md` plus a before/after HTML report. Flags: `--plan`, `--scope=`, `--tier=`, `--first-run`, `--re-scan`, `--reimagine`, `--max-parallel=`. Frontend / mobile only. |
| `/ui-sweep [<phase>]`  | **Project-wide UI/UX specialist sweep**. Goes beyond align — runs 8 UI/UX-specific deep detectors (visual hierarchy, component utilization %, token coverage %, cross-surface consistency, ui-state coverage, responsive matrix, design-language coherence, visual baseline + drift). Phases by user flow (auth / checkout / dashboard / etc.), not by class. Outputs an HTML visual report with screenshots + metrics. Auth-gated routes require an authenticated session; a blocked login-wall render is marked BLOCKED (never scored). Flags: `--plan` (read-only fix plan, stop before FIX), `--baseline-only`, `--first-run`, `--with-iterate`, `--report-only`, `--allow-dirty`. Frontend stacks only. |
| `/ui-crawl [<scope>]`  | **Automated cross-route UI crawler** (v1.2+). Playwright + axe-core. Logs in once, visits every route in the project's route manifest, screenshots at 3 breakpoints + dark mode + RTL, walks in-page tabs, opens dialogs and dropdowns, captures console/network errors, runs axe-core per route, writes a ranked findings JSON + MD. Detect-only — pair with `/ui-crawl-fix` for auto-fix. Flags: `<scope>` (modules), `--smoke`, `--filter=`, `--full-matrix`, `--skip-interactions`, `--refresh-inventory`, `--workers=N`, `--no-dark` / `--no-rtl`. Frontend stacks only. |
| `/ui-crawl-fix [<class>]` | **Wrapper-level auto-fixer for `/ui-crawl` findings** (v1.2+). Patches at shared wrappers (`FormField`, `CrudActions`, `TableActions`, `BaseModal`, etc.) so one fix cascades through hundreds of call sites. Closes `button-name` (the accessible name from an existing i18n key), `label` (for/id wiring), `v-html`-without-sanitize, raw library components, hardcoded translations, `target=_blank` without `rel=noopener` (through the declared link wrapper; none declared → `/security-fix`), empty silent catches. Token-rooted `color-contrast` is a token-value edit — routed to `/polish lift-contrast` (visual diff + a named human approval), never fixed here. Skips human-judgment bugs. Re-runs `/ui-crawl` in verify mode for gap-count parity (diffing a pre-fix snapshot, and a before/after visual diff for pixel-changing classes — `VERIFIED`/`SKIPPED`, never asserted). Clean-tree precondition; i18n-key-resolves-in-every-locale gate. Inherits closure-verb discipline from `align-discipline.md` (align pack). Flags: `<class>`, `--dry-run`, `--plan`, `--safe-only`, `--verify`, `--no-commit`, `--module=`. Frontend stacks only. |

**UI-UX skills:**
- `design-canvas` (v1.27+) — draft a surface / flow / feature as **artboards on one pan/zoom canvas**, **before any product code exists** — a link you send to a client, designer or founder and get "yes, but move that" back, instead of prose they have to picture. The visual form of `/redesign`'s and `/art-direct`'s approval gate, and the only entry point that works on a surface with **no code yet**. Writes solely under `ai/design/canvas/` — never a component, token file or route. Asks one question and refuses to infer it: **`system`** (lift your resolved token + component literals and match exactly) vs **`independent`** (free of the repo — landing pages, greenfield). Draws the **states** (empty / loading / error / overflow), not the happy path alone. Ships a self-contained `canvas.html` that opens in any browser; in Claude Code it also upgrades to the bundled WYSIWYG canvas when present.
- `design-iterate` — generate 3 visual variants (polished / bolder / minimal); screenshot each; user picks.
- `design-token-audit` — design-system drift: raw colour, spacing, type and z-index literals, arbitrary values, re-built or deprecated DS components, proved by computed-style conformance.
- `motion-audit` — `transition-all`, layout-triggering animation, missing reduced-motion branches, off-scale durations, auto-moving content.
- `chart-encoding-audit` — chart honesty per chart library: wrong mark, truncated baseline, dual axes, gaps drawn as data, colour-only series, missing units.
- `ui-state-scan` — missing UI states per surface (loading, empty, error, partial, permission, offline, stale, …), each proved by a state-matrix test.
- `state-matrix` — write (P3 design mode) or lint (gate G12) a feature's UI state matrix over `THR-UI-STATES`.
- `a11y-quick-check` — 60-second a11y pass on one screen or diff for `@ux-reviewer`: a machine lane and a human runbook, each with its real coverage.

#### `/ui-sweep` — step-by-step walkthrough

**The 4 commands you'll actually use**:

| When | Command | Time |
|---|---|---|
| First time only | `/ui-sweep --baseline-only` | ~5 min — screenshots every page; no code change |
| First scan | `/ui-sweep --first-run` | ~30 min — scans + plans + runs phase 1 (foundation: tokens + wrappers); produces HTML report |
| Every day after | `/ui-sweep` | runs the next pending phase (auth flow → checkout flow → dashboard → ...) |
| Add visual polish | `/ui-sweep --with-iterate` | after cleanup, dispatches design-iterate per page in the phase's flow |

**Concrete daily workflow**:

```
# Day 1 — set baseline + run first sweep
/ui-sweep --baseline-only         # before-photos of every page
/ui-sweep --first-run             # scan + plan + phase 1 (foundation)

# Days 2+ — keep running until all phases done
/ui-sweep                          # phase 2 (auth flow)
/ui-sweep                          # phase 3 (checkout flow)
/ui-sweep                          # phase 4 (dashboard)
... etc
/ui-sweep                          # final phase + cross-phase verification
```

**`/ui-sweep` figures out what step you're on automatically.** Just keep running it. Override with `/ui-sweep <phase-N>` for a specific phase, or `--with-iterate` to add visual polish.

**Output you'll see**:
- HTML report at `ai/ui-sweep/report-<date>.html` — screenshots, hierarchy heatmaps, coverage dashboards (e.g., "73% token coverage; target 95%"), cross-surface consistency matrix.
- Visual baselines at `ai/ui-sweep/baseline/<iso>/<page>.png` — comparable across sweeps.
- UI/UX-specific ledger at `ai/ui-sweep/ledger.md` (separate from align's structural ledger).

#### `/ui-crawl` + `/ui-crawl-fix` — paired DETECT → FIX → VERIFY loop

**`/ui-crawl` is the QA-style cross-route crawler.** `/ui-sweep` is the deeper specialist with HTML report + visual baselines; `/ui-crawl` is faster, broader, machine-readable. Use `/ui-crawl` for pre-release sweeps, post-token-change regression scans, and recurring CI; use `/ui-sweep` for quarterly UI/UX cadence.

**Typical loop**:

```
/ui-crawl --smoke               # ~5 min triage — 1 route per module
/ui-crawl                       # full crawl — every route, 3 breakpoints + dark + RTL + axe
/ui-crawl-fix --safe-only --verify   # auto-fix the mechanical findings; re-crawl to confirm
/ui-crawl --filter=<area>       # spot-check a fixed area
```

**What `/ui-crawl` produces**:
- `ai/audits/ui-crawl-inventory.json` — route manifest with dialog/DDL/tab counts.
- `ai/audits/ui-crawl-findings.json` — full machine-readable per-route findings.
- `ai/audits/ui-crawl-findings.md` — human triage report, ranked by severity.
- `tests/crawl/.screenshots/` — 5+ screenshots per route.
- `tests/crawl/.report/` — Playwright HTML report.

**What `/ui-crawl-fix` produces**:
- `ai/audits/ui-crawl-fix-log.md` — per-class summary: closures, commits, routes affected, residual human-triage list.
- One commit per finding-class (`fix(<class>): <verb> <wrapper> — closes <N> findings across <M> routes`).

**Pre-requisites**:
- Dev server running (`http://localhost:3000` by default).
- Test account credentials in `tests/crawl/.env` (gitignored).
- `@playwright/test` + `@axe-core/playwright` (auto-installed if missing).
- `_extracted-idioms.md` populated (selectors + wrapper inventory).

### Code-quality track

| Command           | Purpose                                                                            |
|-------------------|------------------------------------------------------------------------------------|
| `/review-changes` | Multi-axis review (correctness, conventions, perf, security) on diff vs base. Universal secret-scan-method (every file) + coverage-gap (untested new logic) + added-dependency review; uninstalled reviewers run inline, never skipped. |
| `/simplify`       | Surfaces simplification candidates (over-abstraction, dead code, redundancy).      |
| `/quality-audit` | Read-only code-quality audit: every correctness and maintainability detector on a whole repo, by signal on a diff; analyzer lanes first; each candidate refuted before it counts; a fixed class ledger and a GO / GO-UNVERIFIED / NO-GO verdict. /quality-fix closes the findings. |
| `/quality-fix` | Close the findings a /quality-audit report lists, in two lanes: correctness proved failing-first with a concrete input and fixed at the root; maintainability behaviour-preserving under a metric ratchet. Re-detects, sweeps siblings, self-checks its own diff. Stops on contract, data or dependency changes. |

### Database track

| Command            | Purpose                                                                          |
|--------------------|----------------------------------------------------------------------------------|
| `/add-migration`   | Generate a migration matching the project's ORM / migration tool.                |
| `/optimize-query`  | Analyze + rewrite a slow query with EXPLAIN.                                     |
| `/db-audit`        | Read-only data-layer audit: a static lane that runs every database detector (N+1, query shape, index coverage, schema integrity, migration safety, transactions, connections) on any repo, plus a read-only live lane when a database is reachable. Refutes each candidate before reporting, prints a fixed class ledger and a GO / GO-UNVERIFIED / NO-GO verdict; `/db-fix` closes the findings. |
| `/db-fix` | Close the findings a /db-audit report lists, one at a time: re-verify, a failing-first oracle test across the class, a root-cause fix in the project's own primitives, the owning detector re-run, a sibling sweep. Stops and asks before any migration on a populated table, destructive DDL, data backfill or irreversible step. |

### Additional track commands

These ship with their respective packs when the track is selected/detected.

**Security track**

| Command | Purpose |
|---|---|
| `/secret-scan` | Scan repo + commit history for leaked secrets; report findings + remediation. |
| `/dependency-vuln-check` | Audit dependencies for known CVEs, abandoned maintainers, license issues. |
| `/threat-model` | Structured STRIDE threat-model session against a feature / system. |

**Observability track**

| Command | Purpose |
|---|---|
| `/alert-design` | Design alerts for a service (RED + USE + SLO-based); avoids alert fatigue. |
| `/add-slo <service> "<journey>"` | Define one SLO as code: a registry row in `ai/runtime/slos.md`, an OpenSLO / Sloth / Pyrra spec in the repo's generator, generated recording and multiwindow burn-rate rules, and a promtool test that the page tier fires on a fast burn. Never invents the target (`PROPOSED(…)` with an owner instead). `--sli=availability\|latency\|freshness\|correctness`, `--period=<window>` (default: the sibling SLOs', else 30d). |
| `/investigate-incident "<alert or symptom>"` | Read-only incident RCA: at least three competing hypotheses, each tested by an investigator trying to refute it, merged into `ai/runs/<run-id>/reviews/hypotheses.json`; names a root cause only when one survives, else `INCONCLUSIVE` with the settling probes. Never touches production. `--since=<ISO> --until=<ISO>`, `--bundle=<dir>` (an exported incident), `--run=<run-id>`, `--telemetry=<url>` (read-only query endpoint the user names), `--hypotheses=N` (default 3, at most 5). |
| `/postmortem` | Blameless postmortem: timeline, contributing factors, and action items each with a named owner, a future due date and a proof red today — a failing-first regression test or a new seeded `incident-replay` defect. `--run=<run-id>` (an incident run), `--revert=<sha>` (an escaped defect), `--incident=<id> --notes=<path>` (no run). |
| `/triage-errors [--since=24h]` | The daily production read: groups the error tracker's (or log backend's) errors for the window, separates NEW / REGRESSED / RISING from KNOWN, names each one's code line and the release that brought it, and files a redacted Bug card per real group through `/task add`. Read-only on production. |

**Distributed-systems track**

| Command | Purpose |
|---|---|
| `/add-event-handler` | Add an event handler — idempotent / retryable / observable / DLQ-aware. |
| `/add-saga` | Implement a saga (orchestration / choreography) for a multi-step distributed flow. |
| `/design-system` | Produce a system design — service boundaries, data ownership, consistency model. |

**Mobile track**

| Command | Purpose |
|---|---|
| `/add-screen` | Add a screen — route + screen component + navigation wiring. |
| `/optimize-bundle` | Mobile bundle-size + cold-start optimization (app size, startup path). |
| `/mobile-audit` | Read-only mobile audit: lifecycle, a11y, perf, offline, store, platform; device-proved ledger and verdict. |
| `/mobile-fix` | Close /mobile-audit findings, failing-first on a device, across the class. |

**Mobile skills:** `mobile-lifecycle-scan` (process death, background and FGS limits, permissions, timeouts, deep-link payloads, push, OTA) · `mobile-a11y-scan` (native accessibility, 8 classes, judged by `@ux-reviewer`) · `mobile-perf-scan` (lists, identity, render waste, main-thread blocking, image decode, startup, leaks) · `offline-sync-scan` · `store-compliance-scan` (the dated App Store and Google Play gates) · `app-size-scan` · `native-bridge-audit` · `platform-conventions-audit` · `device-harness` (boots a named device and captures evidence). On-device security is the security pack's `mobile-security-scan`, dispatched by `/security-audit`.

**Business track**

| Command | Purpose |
|---|---|
| `/analyze-task` | Turn a rough business idea into numbered rules, cases, user stories and criteria that each name their rule ([`user-story.md`](../templates/snippets/user-story.md)). Writes a technical spec (with a Spec-ID) to `specs/`; build it with `/add-feature specs/<file>`, which consumes the spec instead of re-deriving (the spec→build seam). |
| `/expand-task` | Turn a one-line task into a full implementer-ready prompt with context. |
| `/suggest-metrics` | Recommend the decision-driving KPIs a domain's dashboard should show: detect the domain, inventory the metrics already displayed, diff against the domain's decision-metric set (acquisition/conversion/revenue/retention/ops/product), and recommend the missing high-value ones — each with the decision it drives, the formula, and the data source. Answers "I want to add stats but don't know which." Recommends; does not build the tiles. |
| `/suggest-features` | Analyze the whole product against its domain's feature checklist and **write a file** (`ai/business/feature-recommendations.md`) of the missing high-value capabilities — each one *analyze-task-ready* (what · why · touches · have · warrant · a copy-paste `/analyze-task` line). Also flags what to *defer* (over-builds). The pipeline: `/suggest-features` → pick one → `/analyze-task` (spec) → `/add-feature specs/<id>` (build). The breadth counterpart to `/audit-business` and the feature arm of `/suggest-metrics`. Recommends what to build; does not build it. |
| `/audit-business [<feature>]` | Read-only business audit. Whole repo (no feature, or `--whole-repo`): all six business detectors on the server roots. `<feature>`: the experience, state-graph and invariant axes plus every detector row in the feature's files. Every candidate refuted, a class ledger, a NO-GO / GO-UNVERIFIED / GO verdict; writes only `ai/audits/`. `--classes=<MP,PR,BL,TX,IV,LG,FR,DM,RP,BT,LC,CY>` narrows the families; `--live=<url>` enables the `@business-auditor` walk against a non-production URL. Ends with `/business-fix`. |
| `/business-fix` | Close the findings an `/audit-business` report lists (`<report> \| <finding-id>… \| --all`): re-verify, a failing-first oracle across the class, a root-cause fix in the project's own money / tax / ledger primitive, the owning detector re-run, a sibling sweep. Stops and asks on rounding, tax, business-zone, retention and restatement decisions. |

**Infrastructure track**

| Command | Purpose |
|---|---|
| `/provision-tier` | Provision a new environment tier (dev / staging / prod / DR) — IaC-driven. |

**Data-engineering track**

| Command | Purpose |
|---|---|
| `/add-data-model` | Author a warehouse model (staging / intermediate / fact / dimension) in the project's own layering and naming idiom — declared grain, assertions, and lineage registered *before* the model is exposed to a dashboard. |
| `/audit-data-model` | Audit the analytical model — declared grain, fact/dimension separation, key and SCD correctness, conformed dimensions, join cardinality, layering violations. Read-only; every uniqueness claim carries a `grain-probe` result rather than an assertion. |
| `/audit-data-quality [base-branch]` | Read-only data audit: the ten data-engineering detectors (whole repo with no diff or `--whole-repo`, by signal on a diff), every candidate refuted, a class ledger, the four-floor test table and a NO-GO / GO-UNVERIFIED / GO verdict. `--classes=IN,OR,…` narrows the families. Prints the report; writes nothing into the repo. Ends with `/data-fix`. |
| `/backfill-plan` | Plan a safe backfill or reprocess — bounded scope, shadow target, cost and runtime estimate, validation against the live table, reversible cutover, rollback window. Produces a plan and a ledger; never performs an in-place overwrite. |
| `/data-fix` | Close the findings an `/audit-data-quality` run printed (`<report> \| <finding-id>… \| --all`): each reproduced failing on a scratch target first, fixed at the root, the owning detector re-run across the class. `--write-tests` writes the missing data tests from the four-floor table, each shown red on a planted row first. Stops before a restatement, a published shape change, an OLTP migration, a policy or a deletion. |

**FinOps track**

| Command | Purpose |
|---|---|
| `/cost-model` | Build or refresh the unit-economics driver tree — business unit down to billed dimensions, measured cost per unit, and the declared expectation every guardrail is later measured against. |
| `/cost-review [base-branch]` | Read-only cost audit: the finops detectors on a diff (by signal) or the whole repo (`--whole-repo`, or no diff), every row refuted, priced only from a bill line or a dated pricing page (`candidate-pricing`), a coverage and class ledger, and an APPROVE / REQUEST_CHANGES / BLOCK / UNPRICED verdict. `--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>` narrows the families; the bill lane runs only on `--export=<path>` (FOCUS or CUR) and `--flow-logs=<path>`. Ends with `/cost-guardrails --from-audit`. |
| `/audit-cost-attribution` | Audit whether spend can be attributed to an owner — tag coverage by resource *and by dollar*, shared-cost allocation rules, showback map, and the unallocated bucket that bounds every per-unit number derived from it. |
| `/cost-guardrails` | Two lanes. **Install** (no report): the preventive layer for a `--scope <account\|project\|service\|env>` — pre-merge estimate, creation bounds, lifecycle defaults, anomaly detection, budgets with owners, expiry notifications — each counted only when an offline proof shows it can fire. **Fix** (`--from-audit <report>`, finding ids, or `--all`): closes a `/cost-review` report's findings one at a time, failing first, the owning detector re-run. Asks before any production hard bound, limit value, retention change, deletion or retag. |

**Product track**

| Command | Purpose |
|---|---|
| `/frame-problem` | Produce the problem brief before anyone designs a solution — who has it, the labelled evidence, what they do today instead, the do-nothing baseline, the success/counter-metric pair, kill criteria. Writes a brief, never a spec. |
| `/audit-requirements` | Two lanes. `--spec <spec \| ticket \| path>` audits requirement prose for the defects that survive into code — unfalsifiable criteria, two-reading ambiguity, solution smuggled into the problem, missing edge/error/empty/reversal states, absent non-functional bounds. `--repo` audits what shipped — half-built features, tracking-plan drift, plan-entitlement mismatches, the launch-readiness scorecard — with a class ledger and verdict (`--classes=fs,an,en,lr,tr`, `--feature=<slug>`, `--live=<url>`). |
| `/synthesize-research` | Turn raw research material into findings at the strength the material supports — sources, counts with denominators, evidence class, disconfirming material, explicit limits. Never invents a quote, a participant, or a number. |
| `/define-success` | Define success *and* damage before a change ships — success metric with baseline and target, counter-metric with a rollback threshold, the instrumentation each requires, kill criteria with a named owner and review date. |
| `/to-questionnaire` | Package the decisions you cannot make alone into a questionnaire for the one person who can — each question carrying the decision it unblocks, what changes each way, the answer shape, a deadline, and the default that fires if it goes unanswered. Writes a document to send, never a decision. |
| `/triage-support <message>` | One customer message to a decision: finds the feature in the code, sorts it into BUG / SETTING OR DATA / HOW-TO / FEATURE REQUEST / UNCLEAR with evidence, drafts the reply in the customer's language (never sent, no internal detail, no promised date), and files a card through `/task add` when there is work. |
| `/product-fix` | Close the findings an `/audit-requirements --repo` report lists (`<report> \| <finding-id>… \| --all`): a test that fails first per class, a root-cause fix, the owning detector (or `readiness-score.py --rule=<id>`) re-run, a sibling sweep. Never invents a product fact; asks before changing what a plan grants or costs, a tracking-plan edit, or a shipped placeholder's fate. |

**Learning track (Phase 6 maintenance)**

| Command | Purpose |
|---|---|
| `/detect-drift` | Compare current code against documented conventions in `ai/conventions.md`. |
| `/promote-pattern` | Graduate an emerging pattern from `ai/dynamic/learned-patterns.md` to a convention. |
| `/promote-decision` | Graduate a resolved entry from `ai/dynamic/decisions-pending.md` to a numbered ADR. |
| `/audit-knowledge [base-branch]` | Read-only audit of the AI knowledge layer (`CLAUDE.md`, `AGENTS.md`, `ai/**`, the profile, rules, anchors): five detectors — dead references, stale facts, context load, decision records, memory hygiene — every HIGH refuted, a class ledger and a KNOWLEDGE-STALE / UNVERIFIED / TRUE verdict. `--whole-repo`, `--classes=<family,…>` (`refs`, `facts`, `memory`, `decisions`, `load`, `routed`), `--memory-dir=<dir>` to read host memory. Edits nothing (there is no `--fix`); closed by `/refresh-knowledge --from-audit`. |
| `/recall <query>` | Search the `ai/` memory this loop already wrote — dynamic sinks, the don't-retry failure catalog, ADRs, patterns, runbooks, conventions, archives — and return ranked `path:line` POINTERS. Read-only; adds no sink. `--kind` / `--owner` / `--since` / `--limit` / `--format`. |
| `/refresh-knowledge` | Re-invoke the extraction engine (`extract-codebase-overview` → `_extracted-codebase.md`, chaining `extract-business-context`; plus `extract-base-class-idiom`), diff the new oracle against the old, and update `.claude/codebase-profile.md` + `ai/` on confirmation. Preserves the oracle's approval stamp so the hash mismatch fires. Knowledge layer only — pack re-apply is `/setup-project --refresh`. `--dry-run`. `--from-audit=<report>` (or finding ids, or `--all`) instead closes an `/audit-knowledge` report's findings, each failing first with the engine re-run. |

**DevOps track**

| Command | Purpose |
|---|---|
| `/rollback-deploy` | Roll back the environment to a previous known-good deploy (the recovery pair of `/deploy-stage`); `--to=<version>`. |

**Code-quality / Database / Migration (additional)**

| Command | Purpose |
|---|---|
| `/find-module` | Locate a module, feature, or concept across the codebase quickly. |
| `/migration-review` | Review a DB migration for safety, lock impact, reversibility, deploy order. |
| `/compare-v1` | **The migration audit.** Read-only V1↔V2 parity audit for a feature or `--whole-repo`: `paired-inventory` lanes plus six parity detectors (surface, semantics, side effects, data cutover, cutover routing, parity proof), every row refuted by `@parity-auditor`, a 48-class ledger and a NO-GO / GO-UNVERIFIED / GO verdict. Paired (`--v1 --v2`, V1 read from a `git archive` of the pin), `--live-v1`, or solo from a recorded `--v1-inventory` (never GO). `--mig`, `--runs`, `--classes`, `--out`. Writes only the report; closed by `/find-and-fix --from-audit`. |
| `/security-fix` | Close the findings a /security-audit report lists — one finding at a time, an exploit test that fails first, a root-cause fix, the same detector re-run on the patched line, then a re-audit. |
| `/security-live-scan` | Non-destructive external scan of hosts you own — TLS, security headers, exposed files and admin panels, CORS, open ports, rate limits — against the running frontend and API, scoped to an allow-list you confirm first. |
| `/perf-fix` | Close the findings a /perf-audit report lists, one at a time — re-verify, a failing-first run-invariant oracle across the class, a root-cause fix, guardrails re-measured inside the noise band, the owning detector re-run, a sibling sweep. Never claims a speedup without a measured before/after; stops and asks before changing caching semantics, the data model or infrastructure. |
| `/obs-audit` | Read-only observability audit: logs, traces, metrics, errors, alerts, SLOs, pipeline; class ledger and verdict. |
| `/obs-fix` | Close /obs-audit findings, failing-first at each oracle tier, across the class. |
| `/infra-audit` | Read-only infrastructure audit: IaC, DR, serverless, k8s, edge, DNS/TLS, network; class ledger and verdict. |
| `/infra-fix` | Close /infra-audit findings, failing-first at each oracle tier, with a full re-scan. |
| `/ds-audit` | Read-only distributed-systems audit: queues, outbox, retries, locks, workflows, contracts; verdict. |
| `/ds-fix` | Close /ds-audit findings failing-first on a throwaway broker, across the class. |

### Migration track (when `--include=migration` or auto-detected)

The migration pack ships **two suites** of commands. Use the suite that fits.

#### Suite A — Phased migration (recommended for full V1→V2 work)

| Command                  | Purpose                                                                          |
|--------------------------|----------------------------------------------------------------------------------|
| `/migration-scan`        | Deep V1↔V2 comparison. Reads BOTH codebases. Builds `ai/migration/ledger.md` with every row `unverified` (trust nothing). Outputs `scan-report.md` with structural deltas. `--since=<commit>` for incremental on large repos. `--workspace` for cross-repo aggregation. `--record-v1-inventory` records the V1 lane inventory at the pin into `ai/migration/v1-inventory/<lane>.tsv` (the only writer of it), so later `/compare-v1` runs can audit solo; re-record when the pin or a lane extractor changes. |
| `/migration-plan`        | Reads scan + ledger. Produces `ai/migration/plan.md` — phased plan grouped by domain + dependency. Foundation first. **Honors V2's new structure (no lift-and-shift).** |
| `/migration-phase <N>`   | Executes phase N: AUDIT → GAP-FIND → PORT (V2 conventions) → VERIFY (parity test) → UPDATE ledger. Stops at phase boundary. Modes: default (interactive port-by-port), `--audit-only` (triage; pairs with `/draft-phase-adrs`), `--chain` (unattended port-loop after ADRs accepted). `--feature=<id>` for retry. |
| `/draft-phase-adrs <N>`  | **NEW (M21)** — Decisions-first batch. Reads `phase-<N>.md` audits, drafts one ADR per P0 + cross-cutting decision in `ai/decisions/`. User flips `Status: proposed → accepted` once; `--chain` then runs ports unattended against pre-approved ADRs. Cuts the "same RBAC decision 4 times across 4 features" supervision cost. |
| `/migration-gate <N>`    | Phase exit gate. Confirms every phase-N feature is `done` + `parity_test=passing`. Read-only; refuses on any blocker. Append-only `_history.md` entry on PASS. |
| `/migration-final`       | Full sweep across all phases. Optional `--re-audit` re-runs parity tests. Produces V1 retirement plan with cutover sequence + rollback procedure. |

#### Suite C — Lifecycle commands (M12 — for messy real-world migrations)

| Command                          | Purpose                                                                          |
|----------------------------------|----------------------------------------------------------------------------------|
| `/migration-rollback <N>`        | Restore phase N's pre-run state. Reverts ledger + ported files (managed blocks). User-authored content preserved. Reason mandatory; logged in `_history.md`. Backup directory NEVER auto-deleted. |
| `/migration-replan`              | Regenerate `plan.md` from current ledger. Preserves `done` rows in their original phase numbers; re-phases everything else. Use after rollbacks, after V1 changes, or when day-1 plan ages out. |
| `/migration-park <feature-id>`   | Set a hairy feature aside without blocking the phase gate. Writes `parked/<id>.md` with full context. Reversible via `/migration-unpark`. |
| `/migration-unpark <feature-id>` | Reverse a park. Restores `prior_status` + `prior_phase`. Archives `parked/<id>.md` to `parked/_resolved/`. |
| `/migration-deprecate <feature-id>` | Mark a V1 feature as **never** going to V2. Requires an Accepted ADR. Permanent — no undeprecate. Tenant-impact captured. V1 sunset date documented. Reachability is computed, not typed: `migration-reachability.sh --compute` counts six axes on the pinned V1 snapshot (`--symbol=` per V1 identifier); any live axis halts, a blocked axis halts, and the doc must pass `--lint`. |
| `/migration-workspace-status`    | Cross-repo aggregator (workspace-level). Reads each sibling repo's ledger, reports per-repo summary + cross-repo blockers + phase synchronization. Read-only. |

Workflow (interactive — fully supervised):
```
/migration-scan
/migration-plan
/migration-phase 1
/migration-gate 1
/migration-phase 2
/migration-gate 2
... (repeat per phase)
/migration-final
```

Workflow (batch — recommended for phases with ≥4 features sharing cross-cutting decisions):
```
/migration-phase <N> --audit-only      # produce baseline audits (you watch)
/draft-phase-adrs <N>                  # draft ADRs from audits (you watch)
[user reviews + flips Status: proposed → accepted in each ADR]
/migration-phase <N> --chain           # unattended port-loop (walk away)
/migration-gate <N>                    # phase exit verify (you watch)
```

Why batch: making the same RBAC / permission-slug / payload-shape decision 4× across 4 features in 4 separate `/port-feature` runs is the dominant supervision cost. Doing it once upfront with full phase context cuts ~30% of the per-feature time. Matches `migration-discipline.md`'s rule "Document every intentional behaviour break" by doing it batched, not sprinkled.

Properties:
- **Stack-agnostic** — works for frontend, API, jobs, scripts, anything with identifiable behavior.
- **Trust nothing** — every status reset to `unverified` at scan; `done` requires a passing parity test.
- **No silent ports** — `/migration-scan` and `/migration-plan` write zero code; only `/migration-phase` ports.
- **Phased gating** — next phase blocked until current is green.
- **Decisions-first option** — `--audit-only` + `/draft-phase-adrs` + `--chain` decouples decisions from execution; ADRs are auditable; ports run unattended.

#### Suite B — Per-feature commands (also available; included for finer control)

| Command              | Purpose                                                                          |
|----------------------|----------------------------------------------------------------------------------|
| `/port-feature <n>`  | Port one feature V1 → V2: extract V1 contract → architect V2 → parity tests → impl → audit. Use for one-off ports outside the phased flow. |
| `/find-and-fix <id> \| --from-audit=<report> [finding-id …]` | Default per-row port loop (detect, decide, fix, re-detect, verify, record). `--from-audit=<report>` closes a `/compare-v1` report instead: per finding a failing-first test against V1 as oracle, a fix in V2's own primitive, `paired-inventory` and the owning detector § re-run until quiet, a sibling sweep; rows another pack owns (MG-AZ-1/3, MG-MN-3, MG-I18N-1, MG-TX-1, PP-5) are routed, never closed here. |
| `/migration-status`  | Read `ai/migration/ledger.md`, report done / in-flight / not-started + per-phase. Lighter than `/migration-gate` (no enforcement). |
| `/migration-sync [<scope>]` | **Incremental V1→V2 sync — the live-V1 companion to `/migrate`.** Pulls `v1_root` from its remote (halts on a dirty V1, detached HEAD, failed fetch, or a local ahead of the remote), lists the commits past the watermark in `ai/migration/sync-state.md`, classifies each (`behaviour` / `refactor-only` / `dead-v1` / `mechanical` / `needs: full-port`), writes an analysis of what each change *means* (rules, validations, DTOs, endpoints, schema, API-vs-Web), extends `ai/migration/mapping/<feature>.md` BEFORE editing, then dispatches `/find-and-fix` / `/port-feature`. `changes_in == changes_closed` over three buckets only; the final audit re-reads the raw V1 diff; the watermark advances by contiguous prefix and never past an unresolved commit. |
| `/migration-recheck <description-or-path> \| --phase=<N>` | **Plan-independent V1↔V2 spot-check + fix.** NO plan / phase / ledger required (except `--phase=<N>` mode). Accepts natural-language descriptions, paths, OR `--phase=<N>` to loop a whole phase WITHOUT rollback (done rows audited fresh, status preserved unless drift surfaces). Scans V1 + V2 source FRESH for the area, audits parity, fixes drift in V2 to match V1; updates ledger best-effort. Pass `--register-ledger` to track. The non-rollback alternative to `/migration-rollback <N>` + `/migration-fast <N>`. |
| `/cross-repo-task <subcommand>`           | **Cross-repo blocker registry + drain.** When a port halts with `reason: cross-repo` (e.g., backend route shape change needed). Subcommands: `register`, `list` (`--stale`), `update`, `close`, `reopen`, `drain`. `register` captures the expected contract + writes a paste-ready upstream request; `drain` contract-checks then re-runs `/find-and-fix` (a feature reaches `done` only via a clean drain, not via `close`); `reopen` recovers premature closures. Tracks blockers in `ai/migration/cross-repo-tasks.md`. `/migration-final` blocks V1 retirement while any task is open. |
| `/migration-promote-tier <id> <new-tier>` | **Mid-port tier promotion**. Halt → user demands tier change → backfill artifacts → resume fix loop. Demotion requires `--reason`; security demotion forbidden. |

### Align track (when `--include=align` — opt-in only)

The align pack is **declared-convention enforcement**: it finds live sites that break a convention the project already declares — a lint rule at `error`, a human-written line in `ai/conventions.md`, an ADR, the glossary, the token set, a named wrapper — proves each against the line that declares it, and closes the align-owned rows with EQ / VC / FN proof. 34 classes, AL-01…AL-34, one owner each (`align-detect` § The class ledger). Its own detectors are `convention-oracle` (AL-01–04: invented, split, unenforced, stale doc), `wrapper-adoption-scan` (AL-11, 13, 14, 15, 22), `naming-layout-scan` (AL-16–19) and `convention-ratchet-scan` (AL-29–32); tokens, layers, API contracts, i18n and a11y are dispatched to ui-ux, code-quality, backend and frontend when those packs are installed. Security, performance, data, error handling, dead code, SOLID and complexity are not align classes: they print owner lines and route to `/security-fix`, `/perf-fix`, `/db-fix`, `/quality-fix`.

**Precondition**: a declared convention. The inventory falls back `_extracted-idioms.md` → `codebase-profile.md` → `ai/conventions.md`; with none, every align class prints `N/A (no declared convention)` — run `/setup-project --refine` when the code follows conventions it has not extracted. With none, there is nothing to enforce: `/polish` introduces tokens, envelopes and API or schema naming, and any other convention is the person's line in `ai/conventions.md`. Never a halt.

#### Phased flow (manual — interactive checkpoints)

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/align-scan`          | The read-only audit. Builds the oracle map (`oracle-map.py`: T1 / T2 / T2g / contested), dispatches the four align detectors and every installed owner detector, drops rows whose oracle quote does not resolve (AL-01), refutes every candidate, prints all 34 AL rows and an ALIGNED / ALIGNED-UNVERIFIED / DRIFT verdict. Writes `ai/audits/<date>-align.md` and the same report as `ai/align/scan-report.md`, plus ledger rows at `detected`. Flags: `--changed <base>`, `--scope=`, `--with-owners`, `--first-run`. |
| `/align-plan`          | Reads the ledger + report. Produces `ai/align/plan.md` — phases by AL class, domain, tier and dependency; regressions (AL-30) first, gates (AL-15) in their own phase, UI swaps by domain, enforcement (AL-03, AL-31) last. Routed and pending rows stay out. Cap: 12 rows/phase. |
| `/align-phase <N>`     | Executes phase N row by row through `find-and-align`: ROUTE (owner rows → their fix command) → DETECT (re-run `detector_cmd`) → DECIDE (EQ / VC / FN) → FIX (rule first; only the matched expression) → VERIFY (the proof ladder L0–L13) → RECORD (one commit per row). |
| `/align-gate <N>`      | Phase exit gate. 17-check matrix: ledger completeness, gap parity, net lines on structural rows, no new symbols, line-level scope, re-detect zero, one way per pattern, tests locked, emitted names, value round-trip, non-vacuous, ratchet shrink-only, proof class + VC approval, mechanical + boot, coverage tolerance, per-tier artifacts + idiom citation, oracle cited and unmodified + owner rows routed. Read-only; refuses on any fail or any `NOT RUN` on rows a check applies to. |
| `/align-final`         | Cross-phase sweep. Re-runs the gate's checks over the whole range (one way per pattern across all phases), re-detects every verified row at HEAD, reports routed / pending / parked rows; produces `final-report-<date>.md` with recommendations (T1 rules to add, ratchet baselines, ratification lines, cadence). |

#### Fast flow (per-phase one-shot — mirrors `/migration-fast`)

| Command            | Purpose                                                                          |
|--------------------|----------------------------------------------------------------------------------|
| `/align-fast <N>`  | One-shot for phase N: `find-and-align` per row in disjoint-scope waves with a single committer, the sweep gate after every wave, then `/align-gate <N>`. Same discipline; no human-watch pauses. Heavy rows wait at `pending-review`; VC rows at `pending-approval`. Halts on a dirty tree or red CI. Pre-requisites: `/align-scan` and `/align-plan`. **`--re-audit`**: re-detect every row including `verified` ones. |

#### Sidecar commands

| Command                  | Purpose                                                                          |
|--------------------------|----------------------------------------------------------------------------------|
| `/align-status`          | Read-only progress reader. Per-phase summary, AL class and owner breakdown, halted / parked / pending / stalled rows. Run via `/schedule align-status weekly` for ongoing monitoring. |
| `/align-rollback <N>`    | Undo phase N. Reverts commits via `git revert` (preserves audit trail), restores ledger rows to `detected`, archives halt files. Mandatory user confirmation; cascade warning if later phases depend on phase N. |
| `/align-park <id> [reason]` | Defer a hairy row. Sets `status: parked` with rationale plus `prior_status` / `prior_phase` / `parked_sla_from`; excludes from phase gate. Reversible via `/align-unpark`. Refuses to park a HIGH row (a permission, tenant or auth gate) silently (`--override-high` is recorded) — parking otherwise silences the 24h escalation clock, which keys on `halted`. A legacy owner-class row is routed, never parked. |
| `/align-replan`          | Regenerate the phased plan from current ledger state. Run when plan ages out (codebase changed, parked rows piled up, prior phases revealed sequencing wrong, an oracle file changed). Preserves verified rows; re-phases the rest. Mirrors `/migration-replan`. |
| `/align-recheck <description-or-path>` | **Plan-independent spot-check + fix.** NO plan / phase / ledger required. Accepts natural-language descriptions OR paths. Runs `align-detect` FRESH over the area (the four align detectors + installed owner detectors, the AL-01 quote check, refute-before-report), fixes the align-owned rows through the proof ladder, prints owner lines for the rest; updates the ledger best-effort. Pass `--register-ledger` to track rows going forward. |
| `/align-promote-tier <id> <new-tier>` | Change a row's tier mid-fix, backfilling the new tier's artifacts. Demotion needs `--reason`; an AL-15 gate row never falls below heavy. |

Workflow (manual — fully supervised):
```
/align-scan
/align-plan
/align-phase 1
/align-gate 1
/align-phase 2
/align-gate 2
... (repeat per phase)
/align-final
```

Workflow (fast — recommended for routine phases):
```
/align-scan
/align-plan
/align-fast 1
/align-fast 2
... (per phase from the plan)
/align-final
```

Mixed (manual for heavy phases, fast for routine):
```
/align-scan
/align-plan
/align-fast 1                          # AL-30 / AL-29: regressions and suppressions (fast)
/align-phase 2                         # AL-15: declared permission gates (heavy; supervise per row)
/align-gate 2
/align-fast 3                          # AL-11 / AL-14 / AL-22: imports through the declared wrapper (fast)
... etc
/align-final
```

Properties:
- **Declared, never counted** — every row quotes its oracle; a majority with no declaration is a split for a human to ratify (AL-02, 0 rows); a generated line waits at `pending-ratification`.
- **Proof by class** — EQ by a zero computed-style / compiled-CSS diff, VC only with a named human `approval:`, FN by a behaviour test that fails first. Deterministic sweep-gate steps run before any reviewer.
- **Route, do not absorb** — owner rows go to the owner's fix command with the audit id; align closes an owner's row only when its oracle is T1/T2 and the swap is exact.
- **Closure-verb vocabulary is closed** — 21 verbs (5 structural + 16 functional; see `align-discipline.md`). No new abstractions; functional adds must cite a declared idiom.
- **Tests are read-only** in an align commit; one before-value maps to one after-value across the run.
- **One row = one commit**; re-detect after every fix; gap-count parity (`gaps_in == gaps_closed`) is mandatory.

### The 7 simple commands (start here)

These are the recommended user surface. One command per concern. Deep multi-agent execution. NO phases / halts / ADRs / terminology surfaced. Each takes optional `<scope>` (whole project if omitted for roadmap/align/optimize/polish/audit/unify-surfaces, or natural-language description / explicit path). **`/refactor`** defaults to git-changed paths when scope is omitted — omit whole-repo refactor here; use `/optimize` instead.

| Command | Purpose |
|---|---|
| `/roadmap [<scope>]` | Phased completion plan for an **unfinished** project — maps every intended-but-unbuilt feature via six detectors (stubs / dangling wires / feature asymmetry / spec delta / domain table-stakes / dead-end flows), sized + dependency-phased into `ai/roadmap/plan.md`. Read-only by default; `--build [<N>]` builds ONE phase per run and halts at the phase gate. Single-codebase analog of `/migration-scan` + `/migration-plan`. |
| `/migrate [<scope>]` | Deep V1↔V2 scan + compare + port everything. V1 wins on behaviour; V2 wins on structure. Doesn't leave any live V1 feature behind (skips only dead V1 code). |
| `/optimize [<scope>]` | Make code high-quality at architectural AND tactical level. Phase 0 diagnoses bigger picture (layer violations, god modules, missing abstractions, wrong-level responsibilities, cross-cutting duplication, cyclic dependencies), applies foundations FIRST. Phase 2 closes remaining tactical findings (clean code, refactoring, SOLID, performance, dead code, dedup). Architectural fixes cascade — fixing the right layer dissolves dozens of tactical findings. Stack-agnostic. |
| `/refactor [<scope>]` | Targeted behaviour-preserving refactor only — closed vocabulary from `refactoring-sweep` (extract-method, rename, flatten-conditional, …). No architectural moves, no perf, no dead-code sweeps. Ledger at `ai/refactor/ledger.md`; validator `scripts/validate-refactor-artifacts.sh`. |
| `/align [<scope>]` | Detect where code doesn't follow the project's structure (layering, naming, idioms, conventions, design tokens, a11y, i18n) + fix. |
| `/polish [<scope>]` | Stack-conditional polish. Frontend-* → closed 19-verb vocabulary in `ui-design-sweep` (ui-ux pack v1.1+) covering tokens / wrappers / hierarchy / type-scale / rhythm / density / states / contrast / focus / iconography / motion / tap-target / cta / affordance / surface — sibling to `api-consistency-audit` (backend) and `schema-consistency-audit` (data). Backend-* → API consistency (envelope, error contract, pagination, idempotency, log/metric/trace uniformity, OpenAPI gaps). Data-* → schema consistency (column naming, types, indexes, audit fields, migration patterns). Mobile-* → frontend polish + iOS HIG / Material conformance. Validator `scripts/validate-polish-artifacts.sh § check_frontend_verb_vocabulary` rejects any `closure_verb:` outside the 19-verb set (mirrors how `validate-refactor-artifacts.sh` enforces refactoring-sweep). Distinct from `/enhance-ui` (single-area iteration loop) and `/ui-sweep` (frontend specialist with HTML report). |
| `/audit [<scope>]` | Full-stack engineering audit — universal across stacks. One pass across architecture / SOLID + clean code / security / DB perf / runtime perf / scalability + resilience (13 scale-lens detectors routed via `PROJECT_KIND`) / infra / observability. Cross-axis ranked by `impact-at-target-scale × blast-radius × fix-cost`. Three modes: default (scan + rank + execute), `--plan-only`, `--assess` (senior-engineer narrative). Scale-first targets: `--target-rps`, `--target-vitals`, `--target-cold-start`, `--target-startup`, `--target-bundle`. |
| `/unify-surfaces [<scope>]` | Surface-type unification across the frontend codebase — typed by SURFACE CATEGORY (tables / forms / headers / tabs / filters / buttons / validation) rather than by axis. Inventories every consumer, decides the canonical wrapper, extracts/extends it, migrates every consumer in one cascade-rewrite commit per category. Validation extracts a 3-part pipeline (validator composable + `<ErrorList>` / `<FieldError>` + API-error mapper). Frontend stacks only. |

## `/migrate`

> **Now a migration-pack command** — /migrate is project-scoped (needs a V1/V2 pair + `ai/migration/ledger.md`); it installs per-project via /setup-project with the migration pack, not on the global surface.

Full contract: [`templates/packs/migration/commands/migrate.md`](../templates/packs/migration/commands/migrate.md).

One-command V1→V2 port. Deep multi-agent: internally runs scan + plan + audit + port + verify in parallel waves with V1 as the production reference — **V1 wins on behaviour, V2 wins on structure** (no lift-and-shift). No phases / ADRs / ledger talk surfaced; brief output (features ported, commits, diff stats, test status). Optional scope arg. The simple-surface alternative to the `/migration-scan → /migration-plan → /migration-fast` cycle (still available for power users).

```
/migrate                       # whole project V1→V2
/migrate the orders module     # scoped
```

Shares the orchestrated common-flag set documented under [`/optimize`](#optimize) (`--status`, `--resume`, `--refresh`, `--re-audit`, `--restart`, `--dry-run`, …). Writes to `ai/migrate/progress.md`.

---

## `/upgrade-dep`

Full contract: [`commands/upgrade-dep.md`](../commands/upgrade-dep.md). Adapter coverage: each `templates/tool-adapters/<tool>/adapter.md` (Upgrade-dep bullet).

One-command upgrade of a single dependency, framework or runtime — **any ecosystem** (Node, Composer, pip / Poetry, pub, Bundler, Go modules, Cargo, Gradle / Maven, NuGet, SwiftPM) and **any stack**. An upgrade is a behaviour-preservation claim, so the run refuses to start without the two things that make the claim checkable: the vendor's breaking-change source for the exact version span (**cite-or-halt** — never recollection), and a **parity oracle** whose baseline is captured on the pre-upgrade tree.

The oracle floor is chosen by `PROJECT_KIND`, which is what makes the command work the same on an API, a frontend and a mobile app: suite + boot + route-inventory + contract diff for `backend-*`; typecheck + build + route-mount sweep + bundle delta for `frontend-*` / `mobile-web`; **both** platform targets building plus a launch smoke for `mobile-rn` / `mobile-native` (Flutter and the native toolchains alike); an exported-symbol diff for a library; golden output for a CLI. A project with no oracle gets the cheapest one proposed, installed and committed **first**, so the baseline exists on the old version.

```
/upgrade-dep tailwindcss@4              # framework major with an official codemod
/upgrade-dep laravel/framework@12       # backend major; first-party packages move with it
/upgrade-dep flutter@3.38 --runtime     # mobile toolchain; both platforms must build
/upgrade-dep node@22 --runtime          # CI matrix, Dockerfile, engines, deploy target
/upgrade-dep --all --max-class=minor    # batched sweep that stops before any major
/upgrade-dep --security                 # advisory-driven, smallest fixing version, IDs cited
```

Five upgrade classes decide the ceremony (patch · minor · major-lib · major-framework · runtime). **Majors are never batched** — two majors in one commit range leaves neither revertable. Commits are staged by kind and never mixed: manifest + lock, then the codemod's output **verbatim and alone**, then one commit per breaking-change item, then config re-shaping — so `git revert` on the codemod commit is a real rollback. Runtime-class upgrades move every pin in the repo together (`.nvmrc` / `.tool-versions`, `engines` / `requires-python` / SDK constraint, Dockerfile `FROM`, the CI matrix, the deployment runtime) or halt; a pin that lives outside the repo is named under `Risks:`, never omitted.

Flags: `--all`, `--max-class=`, `--security`, `--runtime`, `--ecosystem=`, `--oracle=`, `--no-codemod`, `--dry-run`, `--allow-prerelease`, `--relock`, `--allow-dirty`, `--stay-on-major`. Closes with the mandatory `Not validated:` / `Risks:` / `Revert:` block plus paste-ready next steps.

**Boundary.** `/migrate` moves *your* code between two apps; this moves a *dependency* under one app. `/dependency-vuln-check` and `/audit --focus=security` produce the list of what is vulnerable or stale — this command closes one row of it. Applying the new version's idioms to code the codemod never touched is `/align`, afterwards.

---

## `/align`

Full contract: [`commands/align.md`](../commands/align.md).

One-command convention-alignment sweep. Deep multi-agent: runs the `/align-scan` audit (the oracle map, every align and installed owner detector, each candidate refuted) and then closes its `## What to do next` through `find-and-align`'s proof ladder — raw imports past a declared wrapper, deep imports, missing required props and gates, file and identifier names, suppressions and ratchets, plus the owner packs' exact-equivalence rows (an existing token, an existing catalog key). Security, performance, error handling and dead code are routed to their owners' fix commands. No phases / terminology surfaced; brief output (findings closed, commits, diff stats, test status). Optional scope arg. The simple-surface alternative to `/align-scan + /align-fast`; for a single narrow area use `/align-recheck`.

```
/align                         # whole project convention drift
/align the sidebar             # scoped
```

**Boundary vs `/unify-surfaces` and `/polish` — decided by the remedy, not by the nouns.** `/align` applies something the project **already documents** — a token, an a11y rule, a naming rule, a layer boundary, a shared helper already named in `_extracted-idioms.md` — in place, with the wrapper left alone. That stays true when a surface noun is in the sentence, so *"our buttons ignore the spacing tokens on the auth pages"* is `/align`, not `/unify-surfaces`. It stops being true when every instance of ONE surface type has to converge on ONE canonical shared implementation that gets extracted, extended, or migrated onto (*"some pages use the shared PageHeader and some roll their own"*) — one shared wrapper for six of the seven categories, and for validation the one 3-part pipeline, so *"standardise form validation everywhere"* lands there too. `/align`'s closed 21-verb set is barred from that work by halts 5 and 10, so it is [`/unify-surfaces`](#unify-surfaces). And when the thing asked for does not exist yet — no token defined, no error contract, no case convention for the API — it is [`/polish`](#polish). The routing table in [`commands/do.md`](../commands/do.md) applies exactly this test.

Shares the orchestrated common-flag set documented under [`/optimize`](#optimize). Writes to `ai/align/progress.md`.

---

## `/optimize`

Full contract: [`commands/optimize.md`](../commands/optimize.md).

Each runs in one shot. End-of-run shows: findings closed, commits made, diff stats, test status — **plus the mandatory honesty clause**: `Not validated:` (what did NOT run + why, or `none — <what fully ran>`), `Risks:` (residual risk worth a human glance, or `none identified`), `Revert:` (the exact git command for the run's commit range). `Tests: green` without naming the negative space is forbidden — the Trusted Summary failure mode applied to the run report. Internal discipline is preserved (V1-parity, no fabrication, gap-count parity, idiom citation) but invisible.

Examples:
```
/migrate                              # whole project V1→V2
/migrate the orders module
/optimize                             # whole project quality
/optimize the dashboard, focus on perf
/refactor src/orders/service.ts       # targeted behaviour-preserving refactor
/refactor                             # git-changed paths only (default scope)
/align                                # whole project convention drift
/align the sidebar
/polish                               # whole project UI/UX polish (frontend only)
/polish the dashboard
/audit                                # whole project engineering + scale audit
/audit --target-rps=50000             # scale lens at 10× target traffic
/audit the orders module --plan-only  # scoped, plan only
```

**Multi-day workflow** — `/migrate`, `/optimize`, `/align`, `/polish`, `/audit`, and `/unify-surfaces` each write to `ai/<cmd>/progress.md`. First run builds the inventory; subsequent runs pick the next pending area automatically. **`/refactor`** is different: it targets explicit paths or git-changed files by default; optional `ai/refactor/progress.md` is session notes only — it does **not** use the inventory / `--refresh` / `--re-audit` / `--restart` / `--ignore-ledger` orchestration. For whole-repo refactors, use **`/optimize`**. See [`commands/refactor.md`](../commands/refactor.md).

**Common flags** (orchestrated simple-surface commands: `/migrate`, `/optimize`, `/align`, `/polish`, `/audit`, `/unify-surfaces` — **not** `/refactor` unless noted in [`commands/refactor.md`](../commands/refactor.md)):

```
/<cmd>                                # next pending area (or first run: build inventory)
/<cmd> <scope>                        # specific area, skip ahead
/<cmd> --status                       # read-only progress report
/<cmd> --resume                       # pick up the in-progress area
/<cmd> --reset <area>                 # mark one area pending (re-run it)
/<cmd> --refresh                      # re-scan codebase, MERGE into progress.md (new → pending, missing → archived, existing preserved)
/<cmd> --re-audit                     # IGNORE cached verdicts; re-detect EVERY area (verified/done rows re-checked; reappearing drift re-fixed). Combinable with scope.
/<cmd> --ignore-ledger                # TRULY FRESH SCAN — act as if no migration/optimize/align/polish was ever done. Backs up ledger + report + progress; re-discovers everything from source; re-creates report. KEEPS ADR pre-check + dead-code exclusion as safety nets. Combinable with scope. Heavier than --re-audit by 30-50%.
/<cmd> --restart                      # WIPE progress, back up to progress-<iso>.bak.md, start over
/<cmd> --dry-run                      # show what would change, no edits
/<cmd> --max-parallel=<N>             # cap concurrent dispatch (default: 5–6)
/<cmd> --exclude=<scope>              # exclude areas
/<cmd> --surface-blockers             # show halted findings explicitly
/<cmd> --allow-dirty                  # proceed with uncommitted changes (default is halt-on-dirty)
/<cmd> --strict                       # forwarded to the pack validator: warnings become failures
/<cmd> --quiet                        # forwarded to the pack validator: minimal output, for hooks / CI
/<cmd> --focus=<list>                 # narrow the axes scanned (/align, /optimize, /polish, /audit)
```

`--restart` does NOT revert any commits already made — use `git` for that.

Two surface-specific additions to that set: `/polish` takes `--no-iterate` (skip the visual-variant generator) and `--stack=<override>`; `/unify-surfaces` takes `--no-iterate`, `--canonical=<category>`, `--keep-ad-hoc=<glob>`, `--exclude-consumer=<glob>` and `--validation-library=<name>`. `/refactor` opts out of the orchestration entirely but keeps `--strict`, `--quiet`, `--allow-dirty`, `--phase-base=<git-ref>` (git range for the net-lines check) and `--ledger=<path>`. [`CHEATSHEET.md`](CHEATSHEET.md) is the generated, exhaustive per-command flag list; this section documents the shared set.

## `/polish`

Full contract: [`commands/polish.md`](../commands/polish.md).

One-command polish sweep, **stack-conditional** via `PROJECT_KIND`. Frontend → visual polish (hierarchy, spacing rhythm, design tokens, missing states, CTA, motion, focus, type scale, iconography — the 19-verb closed vocabulary). Backend → API consistency (envelope, error contract, pagination, idempotency, uniform log/metric/trace, OpenAPI). Data → schema consistency (naming, types, indexes, audit fields, migrations). Mobile → platform conventions (iOS HIG / Material). Brief output. Sibling to `/migrate` / `/optimize` / `/align`; distinct from `/enhance-ui` (single-surface creative iteration) and `/unify-surfaces` (surface-type unification).

```
/polish                        # whole project (frontend: UI/UX; backend: API; data: schema)
/polish the dashboard          # scoped
```

Shares the orchestrated common-flag set documented under [`/optimize`](#optimize). Writes to `ai/polish/progress.md`. Requires `PROJECT_KIND` to be set.

---

## `/audit`

Full contract: [`commands/audit.md`](../commands/audit.md).

One command, full-stack engineering audit against system-design + engineering principles. Detects gaps across **eight axes in one pass** — architecture quality, SOLID + clean code, security (OWASP / auth / tenant / secrets / deps), database performance (schema + indexes + query plans), runtime performance (N+1, hot paths, caching), **scalability + resilience (the differentiating axis — 13 scale-lens detectors: hot-path scan, fan-out depth, sync I/O in critical path, single-instance bottleneck, lock contention, queue back-pressure, write amplification, tenant blast radius, capacity headroom, SLO delta, idempotency gaps, statelessness violations, cold-start cost)**, infrastructure + capacity, observability gaps. Cross-axis ranks findings by `impact-at-target-scale × blast-radius × fix-cost`, generates ONE unified plan, executes in tier order: **P0 scale-blockers → P1 security/correctness → P2 high-leverage scale fixes → P3 architectural foundations → P4 tactical cleanup**.

**Universal across stacks.** Works on ANY codebase — any language, any framework, any project shape:

- **Backends** — Node / TS / Python / Ruby / PHP / Java / Kotlin / Scala / C# / F# / Go / Rust / Elixir / Erlang / Crystal / Haskell / OCaml / Swift, in any framework (Express / NestJS / Fastify / Koa / Django / Flask / FastAPI / Rails / Sinatra / Laravel / Symfony / Spring / Quarkus / Micronaut / Ktor / ASP.NET / Phoenix / Echo / Gin / Fiber / Actix / Axum / Rocket).
- **Frontends** — Vue / Nuxt / React / Next / Remix / Svelte / SvelteKit / Solid / Qwik / Astro / Angular / Lit / Stencil / Preact / vanilla / jQuery legacy, SPA / SSR / SSG / ISR / streaming-SSR / islands / RSC.
- **Mobile** — iOS native (Swift / SwiftUI / UIKit), Android (Kotlin / Compose / Java), React Native, Flutter, Expo, Capacitor / Ionic, .NET MAUI, Kotlin Multiplatform.
- **Data** — Postgres / MySQL / SQL Server / Oracle / SQLite / Mongo / Dynamo / Redis / Cassandra / Neo4j / Elastic / Influx / Snowflake / BigQuery; pipelines (Airflow / Dagster / dbt); streaming (Kafka / Pulsar / Kinesis / RabbitMQ / NATS).
- **CLI / TUI / library / SDK** — startup time, public-API contract, lazy-load gaps, tree-shake regressions.
- **Serverless / edge** — AWS Lambda, Cloudflare Workers, Vercel Edge, Deno Deploy, Fastly Compute, Azure Functions, GCP CFN / Cloud Run.
- **Monorepos / polyglot** — Nx / Turborepo / Bazel / Pants / Lerna / pnpm workspaces / Cargo workspaces / Gradle multi-project. Each subtree's `PROJECT_KIND` drives axis routing for that subtree; cross-`PROJECT_KIND` fixes (e.g., backend idempotency key + frontend retry handler) bundle into one plan row.

**Stack-agnostic by construction**, not by accident. The 13 scale-lens detectors are **shape-based** (entry-point × invoke-rate × cost-per-invoke) rather than name-based. Concrete fingerprint differs per `PROJECT_KIND` — see the stack-conditional detector matrix in `commands/audit.md` (every axis × backend / frontend / mobile / CLI / serverless / data fingerprint cataloged). Specialist agents (`architectural-diagnosis`, `security-auditor`, `database-optimizer`, `system-architect`, `performance-optimizer`) are themselves stack-agnostic. New language or new framework = no detector change required; the agent learns idioms from `_extracted-idioms.md`.

Scale-first by design. Pass stack-appropriate target flags to anchor capacity-headroom + hot-path ranking. Output reports the capacity headroom delta against the target.

Distinct from siblings:
- `/optimize` — code quality + tactical perf only; no security; no scale lens.
- `/security-audit` — security only; no DB / scale / arch.
- `/db-audit` — database only.
- `/perf-audit` — runtime perf only.
- `/audit` — fuses all of the above + adds the 13 scale-lens detectors + cross-axis ranker, applied stack-conditionally. The simple-surface alternative to running them separately.

Specialist flags (in addition to common flags above) — stack-appropriate targets:
```
# Backend / serverless / pipeline (rate-driven)
/audit --target-rps=<N>               # default: 2× current OR 100
/audit --target-p95=<ms>              # default: SLOs from ai/observability.md OR 200

# Frontend (vitals-driven)
/audit --target-vitals=fcp:<ms>,lcp:<ms>,tti:<ms>,inp:<ms>,cls:<n>
/audit --target-bundle=<bytes>        # e.g., 200KB

# Serverless / mobile (cold-start-driven)
/audit --target-cold-start=<ms>

# CLI / library / SDK (startup-driven)
/audit --target-startup=<ms>

# Universal flags
/audit --plan-only                    # scan + rank + write fix-plan; no fixes (executor handoff)
/audit --assess                       # scan + write 8-section narrative assessment; no plan, no fixes (reader handoff)
/audit --focus=<list>                 # narrow axes (security,db,scale,perf,arch,quality,infra,obs)
/audit --skip-p4                      # skip tactical cleanup; focus on P0–P3
```

In a polyglot monorepo, mix flags freely — each `PROJECT_KIND` subtree picks up the flags that apply to it; non-applicable flags are ignored for that subtree.

### `--assess` — senior-engineer narrative assessment

`--assess` is the **read-only narrative mode**. Same eight-axis scan as the default; instead of ranking and executing, it writes `ai/audit/assessment.md` — an 8-section prose report a senior engineer or tech lead can read end-to-end:

1. **What's already good** — load-bearing strengths, with `<file:line>` citations (no empty praise)
2. **What needs improvement** — substantive engineering quality gaps short of redesign
3. **What should be unified** — visible inconsistencies across instances of the same surface/pattern
4. **What should be extracted or shared** — repeated logic / markup / styles / queries / DTOs / utilities to promote
5. **What should be simplified** — over-abstraction, unnecessary wrappers, premature interfaces
6. **What should be redesigned** — architecturally wrong, needs rework not cleanup
7. **What should be removed** — dead code, unused styles / components / DTOs / endpoints
8. **What should be optimized** — concrete performance / scale / cost wins

Closes with a 3–5 sentence verdict and a paste-ready `## Actionable next steps` block routing each section to its execution command (`/optimize`, `/polish`, `/unify-surfaces`, `/align`, `/security-audit`, or `/audit` without flag to execute).

**Stack-conditional rendering** — frontend-* inlines component / composable / state-management / routing / styling / design-system / a11y / typing narrative; backend-* inlines module / DTO / validation / guards-interceptors-filters / repository / transaction / API-design / testing narrative; mobile / data / serverless inherit the 8 sections with stack-appropriate axis emphasis.

Distinct from `--plan-only`:
- `--plan-only` writes `ai/audit/plan.md` — ranked P0–P4 fix-plan, closure verbs, citations, for an executor (agent or human) to act on.
- `--assess` writes `ai/audit/assessment.md` — narrative prose for a reader (stakeholder / tech lead / new joiner).
- Both are read-only and mutually exclusive. Both run the same Phase 1 multi-axis scan underneath; only the rendering differs.

```
/audit --assess                       # whole project, narrative assessment
/audit --assess apps/web              # scoped to one workspace
/audit --assess --focus=arch,quality  # narrative scoped to specific axes
/audit --assess apps/api              # senior-engineer write-up of the NestJS backend
```

## `/unify-surfaces`

Source: [`commands/unify-surfaces.md`](../commands/unify-surfaces.md). Adapter coverage: each `templates/tool-adapters/<tool>/adapter.md` (Unify-surfaces pack bullet).

**One command, surface-type unification across the entire frontend codebase.** Sibling to `/polish`, but typed by SURFACE CATEGORY instead of by axis. Where `/polish` operates per-axis (tokens / rhythm / motion / type-scale / states), `/unify-surfaces` operates per-surface-type (tables / forms / headers / tabs / filters / buttons / validation). They compose: `/unify-surfaces` first to consolidate the wrappers, then `/polish` to polish each canonical wrapper to spec.

**When a surface noun is not enough.** A named surface type is evidence, never the verdict. `/unify-surfaces` is the answer when the remedy is that every instance of that type end up going through ONE canonical shared implementation — including when the ask is phrased *"some pages use the shared PageHeader and some roll their own"*, where the bespoke headers must be reconciled INTO the canonical shape. "Shared implementation" rather than "wrapper" is load-bearing: six categories converge on one wrapper, **validation converges on the one 3-part pipeline** (§ the category table below), so *"standardise form validation everywhere"* is `/unify-surfaces` even though nothing here extracts a single wrapper. When the wrapper is not what changes and a token or a11y rule the project already documents is simply applied where it drifted, that is [`/align`](#align) even though a surface type was named. When the axis does not exist yet, that is [`/polish`](#polish).

### The 7 default categories

| Category | What gets unified |
|---|---|
| **tables** | List/data table chrome — header row, filter bar position, pagination, empty/loading states, action column, density toggle |
| **forms** | Form layout — field rhythm, label placement, input width grid, fieldset grouping, submit-row position, dirty cue |
| **headers** | Page header — title + subtitle + breadcrumb + actions zone, height, spacing, sticky behaviour |
| **tabs** | In-page tabs — strip, indicator, active state, badge, overflow, body container |
| **filters** | List-page filter panel — search + dropdowns + date-range + chip-display + clear-all + position |
| **buttons** | Button primitive variants — primary / secondary / tertiary / danger / ghost; size scale; loading / disabled / pressed; tap-target floor |
| **validation** | **3-part pipeline** — frontend validator composable + `<ErrorList>` / `<FieldError>` rendering + API-validation-error mapper that turns server `{field: [msg]}` into field-level errors. Not a single wrapper — a system. |

### The pipeline (silent, per category)

1. **INVENTORY** — find every consumer of this surface type across the codebase.
2. **DECIDE CANONICAL** — `_extracted-idioms.md § Wrappers` if named there; else cluster by shape and pick the most-used; else halt + ask.
3. **EXTRACT / EXTEND** — extend the existing shared wrapper, or extract a new one from the chosen consumer.
4. **MIGRATE CONSUMERS** — rewrite every non-canonical consumer in **one cascade-rewrite commit per category** (the point of unification).
5. **VERIFY** — typecheck + lint + scoped tests + visual-regression on non-target surfaces (must not change).

### Validation pipeline (special-cased)

Forms-then-validation order ensures each form is on the canonical layout before its validation gets unified. The validation category extracts:

- **Frontend validator composable** — single source of truth for declaring per-field rules (e.g., `useFormValidation()`).
- **Error rendering primitives** — `<ErrorList>` + `<FieldError>` with one convention for placement, tone, required-field marker, summary location.
- **API-validation-error mapper** — wired as a global response interceptor; turns server errors into field-level errors the composable attaches.

Migration order: ship the 3 primitives → wire the API mapper → migrate forms one at a time (each removes its bespoke validator + bespoke error renderer + bespoke server-error handler, replacing all three with the unified pipeline).

### Examples

```
/unify-surfaces                                 # all 7 categories, whole project
/unify-surfaces --surfaces=tables,filters       # only list-page surfaces
/unify-surfaces --surfaces=validation           # form-validation pipeline only
/unify-surfaces --surfaces=headers,tabs         # page chrome only
/unify-surfaces the orders module               # scoped — only orders pages
/unify-surfaces "the customer-facing pages"     # semantic scope
/unify-surfaces --canonical=tables=src/shared/ui/BaseDataTable.vue --canonical=headers=src/shared/ui/PageHeader.vue
```

### Multi-day workflow + common flags

Same flag set as `/migrate` / `/optimize` / `/align` / `/polish` / `/audit` — `--status` / `--resume` / `--re-audit` / `--refresh` / `--restart` / `--ignore-ledger` / `--max-parallel` / `--exclude` / `--surface-blockers` / `--dry-run`. Plus category-specific:

- `--surfaces=<list>` — subset of the 7 categories.
- `--canonical=<category>=<wrapper-path>` — force canonical wrapper (overrides idioms + inventory). Repeatable.
- `--keep-ad-hoc=<glob>` — preserve specific consumers as ad-hoc (legacy / one-offs).
- `--validation-library=<name>` — when 2+ form libraries are present, pick one.

### Output

```
Unify-surfaces complete

Stack:               frontend-vue
Scope:               whole project
Categories:          7 / 7 done

  buttons       canonical=<BaseButton>(5 variants)        298 / 312 consumers migrated
  headers       canonical=<PageHeader>(extracted)          47 /  47 consumers migrated
  tabs          canonical=<RouteTabs>(extracted)           14 /  14 consumers migrated
  forms         canonical=<BaseForm>(extended)             31 /  31 consumers migrated
  tables        canonical=<BaseDataTable>(extended)        24 /  24 consumers migrated
  filters       canonical=<FilterPanel>(extracted)         22 /  22 consumers migrated
  validation    pipeline=useFormValidation+ErrorList+apiErrorMapper  31 forms wired

Wrappers extracted: 4   Wrappers reused/extended: 3   Variants removed: 18
Commits: 7 (one per category)  Diff: +2,148 / -5,492 = -3,344 lines
Tests: 487/487  Visual-regression: target-only  Bundle: -2.1%  a11y: 81 → 96
```

### Pre-requisites

- `PROJECT_KIND` is `frontend-*` (or `mobile-web` / `mobile-rn`). Halts on backend / data / library / CLI.
- `_extracted-idioms.md` present. `§ Wrappers` may be empty: extracting the first wrapper is this command's job.
- Mechanical CI green; working tree clean (or `--allow-dirty`).
- Playwright MCP wired (visual-regression gate; soft-fails to text-only).

## `/refactor`

Source: [`commands/refactor.md`](../commands/refactor.md). Pack overlays: `templates/packs/{code-quality,backend,frontend,mobile}/commands/refactor.md`. Adapter coverage: [`templates/tool-adapters/_refactor-pack-coverage.md`](../templates/tool-adapters/_refactor-pack-coverage.md).

For phase-by-phase or per-feature control, the detailed pack commands (`/migration-scan`, `/migration-plan`, `/migration-phase`, `/migration-fast`, `/migration-gate`, `/migration-final`, `find-and-fix`, `/align-scan`, `/align-plan`, `/align-phase`, `/align-fast`, `/align-recheck`, etc.) live under `templates/packs/migration/commands/` and `templates/packs/align/commands/`. Documented in [`docs/REFERENCE.md`](REFERENCE.md).

### Universal entry point — `/do`

`/do <description>` is the meta-router. Takes any natural-language description, picks the right specialized command, dispatches. Use when you don't remember the command name. Examples:

```
/do enhance the sidebar          → /enhance-ui
/do add a refund button          → /add-feature
/do fix the order list crash     → /fix-bug
/do audit security               → /security-audit
/do clean up the auth module     → asks: align? enhance? migration-recheck?
```

For high-confidence intent, `/do` dispatches silently. For ambiguous, asks one question. For no-match, halts with available commands listed.

### Testing track

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/run-tests [<scope>]` | Run the project's test suite (or scoped subset). Detects vitest / jest / pytest / playwright / etc. Reports pass/fail/coverage delta. Called by `/align-phase`, `/migration-fast`, `/find-and-fix` VERIFY steps. |
| `/add-test`            | Author a new test (`--review` dispatches `test-reviewer`). Phase-6 mutation gate: a core assertion must go red when its SUT branch is broken. |
| `/flaky-test-hunt`     | Debug intermittent failures (runner-conditional 5-run repro loop). |
| `/tdd [<feature>]`     | Red→green→refactor TDD loop — dispatches the `tdd-orchestrator` agent (failing test first, minimal pass, refactor under green). |
| `/test-audit` | Read-only test-suite audit: every testing detector on a whole repo, by signal on a diff; each candidate refuted before it counts; a fixed class ledger and a GO / GO-UNVERIFIED / NO-GO verdict. /test-fix closes the findings. |
| `/test-fix` | Close the findings a /test-audit report lists: prove each failing-first with its testing oracle, fix the test not the code, check the fix's own diff for tampering, re-detect, sweep siblings, run the whole suite shuffled. Stops on a spec-test conflict. |
| `/walk-scenarios <flow>` | A tester's walk through one flow: writes its cases (the normal one and the what-ifs: wrong state, late or repeated event, two at once, a refused role, a service down, an undo, another feature in between), traces each through the code, and says which pass, which break and which no test covers. Writes the sheet `ai/scenarios/<flow>.md`, no test and no code. `--diff` walks the flows a diff touches; `--live <local-url>` runs the risky cases on a dev server. |

### DevOps track

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/deploy-stage`        | Deploy current branch to staging. Detects deploy mechanism (Helm / k8s / Vercel / Netlify / etc.). Pre-flight + monitor + report. Halt-on-red. |
| `/dockerize`           | Add Dockerfile + docker-compose. |
| `/add-ci`              | Add CI workflow. |
| `/devops-audit` | Read-only CI/CD audit: gates, caches, releases, deploys, images, compose; verdict. |
| `/devops-fix` | Close /devops-audit findings failing-first, diff-guarded. |
| `/release` | Production progressive release (canary, blue-green, flag ramp, rolling) of a READY run. Reads the project's own release rule first (`CLAUDE.md` and its imports, the `git` block of `.claude/task-flow.json`): where the project names its own release flow, that flow is the release, `/release` says so in its first line, refuses `--execute` and `--resume`, and ends `Result: PROJECT-OWNED`. Refuses with `NOT READY` unless the run's verdict is PASS at HEAD, the baseline diff is explained and staging holds a `GREEN — PRODUCTION-GRADE` row for the artifact digest. Plans by default (writes the run's `release.md`, contacts nothing); `--execute` performs one H3-approved step at a time, `--resume` continues from the last PROMOTED step. `--run=<run-id>`, `--strategy=canary\|blue-green\|flag-ramp\|rolling`, `--steps=<pcts>`, `--hold=<duration>`. |

### Documentation track

| Command                | Purpose                                                                          |
|------------------------|----------------------------------------------------------------------------------|
| `/add-runbook`         | Author an ops runbook (incident response / deploy / rollback / cutover). Standard sections: trigger, prerequisites, verify-after-each-step, rollback, common failures. |
| `/add-adr`             | Author an Architecture Decision Record. |
| `/doc-refresh [base]`  | Three modes over one engine (`doc-claims.py`) and six detectors. **Default:** the post-change refresh — re-derives the knowledge files the diff touched and runs the gates on the diff scope (PRODUCTION-GRADE / INCOMPLETE). **`--audit`:** read-only docs audit, every candidate refuted, a class ledger and a GO / GO-UNVERIFIED / NO-GO verdict in `ai/audits/<date>-docs.md`. **`--from-audit=<report>`:** closes that report's findings one at a time, failing first; never edits a doc that is the contract to match the code. `--whole-repo`, `--classes=<family,…>`, `--network` (external links), `--no-exec` (skip the quickstart container lane). |

### Other tracks

Security (`/security-audit`), observability (`/log-tail`, `/add-tracing`, `/add-metrics`, `/add-telemetry`), database (`/add-migration`, `/optimize-query`, `/db-audit`), performance (`/perf-audit`, `/profile-perf`, `/bundle-perf`), algorithms (`/design-algorithm`, `/analyze-complexity`), infrastructure (`/k8s-generate`, `/audit-iam`, `/cost-audit`), distributed-systems (`/audit-distributed-tx`). ai-engineering (`/add-ai-feature` — build an LLM feature end-to-end with a mandatory eval gate + a `@llm-security-reviewer` handoff; `--from-audit=<report>` (finding ids, or `--all`) instead closes an `/ai-audit` report's engineering findings, each failing first; `/ai-audit` — read-only six-axis sweep of an existing AI surface (eval coverage, prompt, retrieval, ANN index, agent budgets, gateway/cost), dispatching the pack's detector skills and routing the trust boundary to `@llm-security-reviewer`; `/add-eval-set` — retrofit a regression-gating eval harness onto an LLM feature that has none, closing `eval-run`'s no-harness HALT. Secured by the security pack).

> **Algorithms track** (stack-agnostic) — the *reasoning* layer above profiling. `/design-algorithm <problem>` models a problem, derives the complexity budget from the input scale, weighs candidate approaches, proves the chosen one correct, and implements it with property + adversarial tests (`--plan` stops at the brief; `--scale=<spec>`, `--budget=<class>`, `--candidates=<n>`, `--no-tests`). `/analyze-complexity [<path>]` is the read-only algorithms audit: three detectors (`complexity-scan`, `algorithm-contract-scan`, `numeric-stability-scan`) on the whole repo by default, every candidate refuted, each class proved by cap arithmetic and an operation count, a class ledger and a FINDINGS / CLEAN-UNVERIFIED / CLEAN verdict; `--diff[=<base>]` scopes it to the last commit (or a base), `--classes=<list>` narrows the dispatch, `--include-cli` adds CLIs and scripts to the roots, `--plan-only` stops before grading. It edits nothing — there is no `--fix`; `/design-algorithm --from-audit=<report>` (finding ids, or `--all`) closes its findings, each with a V-oracle that fails first. Both drive the `algorithm-designer` agent — the *reasoning* complement of `performance-optimizer` (which *measures* runtime): wrong-algorithm/data-structure is found here by deriving complexity, slow-query/N+1/I/O is found there by measuring, and each hands off to the other.

### `--plan` works on every generated command

Every generated command supports `--plan`. Example:

```
/add-feature checkout --plan
# → writes .claude/plans/add-feature-checkout-<ts>.md
# → exits before any code is written

# Execute it in-place (executor sub-agents run on Sonnet):
/execute-plan .claude/plans/add-feature-checkout-<ts>.md
# → implements Steps + Outputs, honours Constraints, runs Verification, auto-audits via /verify-plan
# ...or hand the plan to a different tool / a human instead, then audit:
/verify-plan .claude/plans/add-feature-checkout-<ts>.md
# audits drift between plan and final implementation
```

---

## `/roadmap`

Source: [`commands/roadmap.md`](../commands/roadmap.md).

One command, **phased completion plan for an unfinished project** — the single-codebase analog of `/migration-scan` + `/migration-plan`. Where `/audit` ranks *defects in code that already exists* and `/migrate` ports *features that exist in a V1*, `/roadmap` maps **what is intended but not yet built** and orders the build. **Read-only by default**: it writes `ai/roadmap/plan.md` (the phased plan, which doubles as the ledger) and stops.

Six completion detectors reconstruct the "done" reference a single project has no oracle for: **stubs & placeholders** (TODO/FIXME, not-implemented bodies, mock data wired to real surfaces), **dangling wires** (route↔handler↔UI gaps, partial CRUD, ungated flags), **feature asymmetry** (entities missing the slices their siblings have), **spec delta** (README / PRD / ADRs / `CLAUDE.md` / issues promise it; code lacks it), **domain table-stakes** (capabilities the inferred `PROJECT_KIND` implies but the code lacks), **dead-end flows** (journeys that stop half-built). Every row cites `<file:line>` evidence — no phantom features.

Rows are deduped, sized (trivial / standard / heavy), dependency-ordered, and grouped into phases (foundations → domains → polish). `--build [<N>]` executes **one phase per invocation** in dependency-ordered parallel waves, verifies, has a fresh read-only reviewer check each row's diff against the row (nothing missing, nothing extra), marks rows `done`, and **halts at the phase gate** — never all-at-once, so each landing is small and revertible. Re-run `/roadmap` to re-map; it converges to zero like `/migration-final`.

Pass `--goal "<intent>"` to fold requirements that aren't in the code or docs yet into the map — your words become authoritative intended-state (detector 4), so it covers what only exists in your head (e.g. *"anti-download protection; pluggable storage, selectable"*) and even re-defines a feature that already works (local-only storage → a gap, given the goal).

Flags: `--goal "<intent>"`, `--build [<N>]` (build one phase), `--status` (read-only progress), `--refresh` (re-map + merge), `--exclude`, `--no-table-stakes`, `--max-parallel`, `--allow-dirty`, `--dry-run`. Under `--build`, the run summary carries the same `Not validated:` / `Risks:` / `Revert:` honesty lines as the other simple-surface sweeps.

---

## Workflows

### First setup of a new project

```
cd /path/to/empty-folder
```

In Claude Code:

```
/setup-project "build a SaaS multi-tenant invoicing app with Next.js + Django"
```

Phase 1 detects CREATE mode (empty folder + prompt). Result: full scaffold + tooling for the detected stack + selected tracks.

### First setup of an existing project

```
cd /path/to/existing-repo
```

In Claude Code:

```
/setup-project
```

Phase 1 detects ENHANCE mode (code exists, no prior setup). Phase 2 profiles the codebase. Phase 3 produces a plan ("here's what I found, here's what I'll add"). After approval, Phase 4 applies — never overwriting your custom work.

Want a preview first?

```
/setup-project --dry-run
```

Plan shown, no writes.

### Refresh a stale setup

When the existing setup is older than this command, has accumulated drift, or needs a structural upgrade:

```
/setup-project --refresh
```

What happens:
1. **Phase 0 — Backup** to `.claude/backups/<YYYYMMDD-HHmm>/`. Always.
2. **Phase 0 — Extract** prior knowledge: ADRs, validated corrections, project intent. Read into memory.
3. **Phase 2 — Re-detect** the current codebase. Preflight selects only the packs the profile names plus the always-on ones (`delivery` among them); a pack that is detected but not in the profile is `PROPOSED` in the ledger, not installed.
4. **Phase 3 — Plan** with old + new merged. Annotates "from prior" vs "from code" per item.
5. **Phase 4 — Bring every file to the current Refract, keeping the project's lines.**
   - **4.1** `apply-baseline-sync.sh` updates the baseline files Refract shipped and keeps the ones you edited. It merges no hook entry or permission denial into a `.claude/settings.json` you edited: the missing ones go to `.claude/_proposed-settings-hooks.diff`, named in the ledger — `git apply` it (hooks and denials), or re-run the script with `--apply --wire-hooks`, which wires the hooks only.
   - **4.2** `apply-study-decisions.sh` hands every installed file that differs from its pack file to `merge-decide.py`, which three-way merges it against its exact base (the pack version a committed version of the file equals). A line you changed or removed stays as you have it; a clash keeps your side and is listed in `.claude/_merge-decisions.md`; a file you edited with no exact base → DEFER, listed, never woven. A contract paragraph the pack marks — the reviewers' `refract/findings/v1` clause — is inserted whatever the verdict. A pre-orchestrator `add-feature.md` is superseded by the delivery command, its project lines carried into it and into the lane skills.
   - **4.6 / 4.8** anchors and adapters; the AGENTS.md discipline block is merged three-way too.
6. **Phase 5 — Audit** vs the backup; reports preserved-vs-dropped.

Every decision is a row in `.claude/_refresh-decisions.md`, keyed by its own prefix and updated where it stands, so a second refresh on an unchanged tree writes nothing.

To preview:

```
/setup-project --refresh --dry-run
```

### Refine — make output project-specific

After CREATE / ENHANCE / REFRESH, artifacts can still feel generic ("your service layer" instead of `app/services/billing.py:Billing`). REFINE deepens them.

```
/setup-project --refine
```

What happens:
1. Phases 2.7–2.12 run deep extraction (domain entities, architecture, e2e flows, conventions, perf, failures).
2. Phase 4.6-DEEP rewrites ONLY the `## Project-specific` blocks of generated artifacts.
3. Phase 4.7-DEEP refreshes `ai/` knowledge from deep extraction.
4. Phase 4.8-DEEP re-syncs every selected non-Claude adapter from the deepened source.
5. Phase 5.5 reports per-artifact density score in `.claude/_setup-quality.md`.

**Idempotent.** Re-running converges. When no further refinement available: "plateau reached" and exit without writes.

Common pattern for half-set-up legacy projects:

```
/setup-project --enhance --refine
# ENHANCE first (fill gaps), then REFINE (deepen the now-complete set)
```

### V1 → V2 migration

For a real V1+V2 codebase migration. Use the **5-command phased flow** (M10).

**Step 1 — Bootstrap migration tooling in V2.**

```bash
cd /path/to/v2-repo
```

In Claude Code:

```
/setup-project --include=migration
```

What happens:
- Phase 2 Step 16 looks for V1 layout. If V1 is a sibling directory or different repo, the command may prompt: "Where is V1?" — answer with the absolute path.
- Phase 4.2 ships the migration pack: rule, patterns, agents, skills, and 21 commands — `/migrate` itself + `/migration-sync` (incremental commit-delta sync with a live V1) + the phased flow (`/migration-scan`, `/migration-plan`, `/migration-phase`, `/migration-gate`, `/migration-final`) + `/port-feature` + `/find-and-fix` + `/migration-fast` + lifecycle commands (`/migration-status`, `/migration-replan`, `/migration-rollback`, `/migration-recheck`, `/migration-park`, `/migration-unpark`, `/migration-deprecate`, `/migration-promote-tier`, `/draft-phase-adrs`, `/compare-v1`, `/cross-repo-task`).
- Phase 4.6 anchors every migration artifact to your V1 root + V2 root + cutover mechanism.
- The merge matrix decides per command — ADD if no project equivalent, SKIP-with-redirect if you already have a specialized version.

**Step 2 — Deep scan (build the ledger).**

```
/migration-scan
```

Reads BOTH V1 and V2 codebases. Builds `ai/migration/ledger.md` with every row `unverified` (trust nothing — even prior `done` claims reset). Outputs `ai/migration/scan-report.md` with structural deltas and recommended phasing.

**Step 3 — Generate phased plan.**

```
/migration-plan
```

Reads scan + ledger. Produces `ai/migration/plan.md` — phases grouped by domain + dependency. Foundation first (auth, tenant, infra). Each phase has measurable exit criteria. **Honors V2's NEW structure — never lift-and-shift.**

**Step 4 — Run phase 1.**

```
/migration-phase 1
```

For every feature in phase 1:
1. **AUDIT** — compare V1 vs V2 behavior across inputs / outputs / errors / auth / side effects / perf.
2. **GAP-FIND** — classify as `parity-clean` / `missing-in-v2` / `divergent` / `intentional-break`.
3. **PORT** — only if gaps exist. Uses V2 conventions (cite V2 patterns/helpers/base classes). No lift-and-shift.
4. **VERIFY** — re-run audit; parity test must pass.
5. **UPDATE LEDGER** — flip status to `done` only after verify-green.

Optional: `/migration-phase 1 --feature=<id>` for retry of one feature; `/migration-phase 1 --audit-only` for triage.

**Step 5 — Phase 1 exit gate.**

```
/migration-gate 1
```

Read-only. Confirms every phase-1 feature is `done` + `parity_test=passing`. **Refuses on any blocker.** Don't start phase 2 until this returns PASS.

**Step 6 — Repeat for each phase.**

```
/migration-phase 2
/migration-gate 2

/migration-phase 3
/migration-gate 3

... (per phase from the plan)
```

**Step 7 — Final sweep + V1 retirement plan.**

```
/migration-final
```

Confirms every feature complete across all phases. Optional `--re-audit` re-runs parity tests against current state (catches drift since gate). On COMPLETE: writes `ai/migration/retirement-plan.md` with cutover sequence + rollback procedure.

#### Hard rules for migration (from `migration-discipline.md`)

- **One feature per PR.** No port + redesign + perf + new-feature in one PR.
- **Parity is non-negotiable.** Parity tests must pass before status=done.
- **Perf uplift only when parity-preserving.**
- **Every intentional behavior break = ADR.**
- **Trust nothing.** Every `done` claim re-verified before retirement.
- **V2 is the new structure.** Cite V2 patterns/helpers when porting; never lift-and-shift.
- **Foundation first.** Auth / tenant / shared infra always go in phase 1.

### Codebase alignment — enforce the conventions you already declare

For an existing codebase whose live code has drifted from its own declared conventions: raw imports past the shared wrapper, deep imports, a missing permission gate on a destructive action, files and identifiers that break the naming rule, reasonless suppressions, a growing lint baseline, a migration the ADR declared and nobody finished. Use the align pack — single-codebase (no V1/V2 split), the same atomic-fix discipline as migration, turned inward. It is **not** a security, performance or dead-code sweep: those classes belong to their packs (`/security-audit`, `/perf-audit`, `/db-audit`, `/quality-audit`), and align prints one owner line for each.

**Step 1 — Confirm preconditions.**

```bash
cd /path/to/your-repo
```

In Claude Code:

```
/setup-project-health
```

Align needs something declared to enforce: a lint rule at `error`, a human-written line in `ai/conventions.md` / `ai/architecture.md` / `ai/modules.md`, an ADR, a glossary, a token set or a named wrapper. The inventory falls back `_extracted-idioms.md` → `codebase-profile.md` → `ai/conventions.md`. With nothing declared, every align class prints `N/A (no declared convention)`:

```
/setup-project --refine                  # writes the declarations down; a human ratifies generated lines
```

Mechanical CI (lint / typecheck / build / tests) MUST be green at HEAD before a fix phase. Use `/check-health` (from `code-quality` pack) to verify. The audit itself is read-only and runs on any tree.

**Step 2 — Install the align pack.**

```
/setup-project --include=align
```

What happens:
- Phase 4.2 ships the align pack: rule (`align-discipline.md`), 6 skills (`align-detect`, `convention-oracle`, `wrapper-adoption-scan`, `naming-layout-scan`, `convention-ratchet-scan`, `find-and-align`, with their scripts `oracle-map.py`, `name-check.py`, `align-sweep-gate.py`), 13 commands (`/align-scan`, `/align-plan`, `/align-phase`, `/align-gate`, `/align-final`, `/align-status`, `/align-fast`, `/align-recheck`, `/align-replan`, `/align-rollback`, `/align-park`, `/align-unpark`, `/align-promote-tier`), 4 auditor agents, 2 patterns, validator script.
- Phase 4.6 anchors every align artifact to your codebase root + test runner + lint commands + (frontend) the computed-style / visual harness.
- Owner detectors run when their packs are installed: ui-ux `design-token-audit` (tokens), frontend `i18n-scan` / `a11y-code-scan`, backend `edge-error-scan` / `api-consistency-audit`, code-quality `architectural-diagnosis` (always installed).

**Step 3 — The audit.**

For an UNTOUCHED codebase that's never been aligned, use `--first-run`:

```
/align-scan --first-run                  # caps each class at 20 rows; the rest print Live, unreviewed
```

For incremental validation on a single module before a full sweep:

```
/align-scan --scope=src/auth/ --first-run    # validate the workflow on one module first
```

For routine cadence sweeps, the full audit, or a branch diff:

```
/align-scan
/align-scan --changed origin/main        # keep a branch from adding drift
```

What it does: builds the oracle map (`oracle-map.py`: rules at `error` per package and whether CI lints them, human-written lines, ADRs, the glossary, wrappers, exports, baselines; generated lines tagged T2g; contested rows), dispatches the four align detectors and every installed owner detector, drops every candidate whose oracle quote does not resolve (AL-01), refutes the rest in a separate verifier (`refute-before-report.md` § 10, after `precedents/align.md`), and prints all 34 AL rows — `checked`, `N/A`, `blocked`, `NOT RUN`, `Live, unreviewed`, `Live, ratcheted` or `routed` — with the verdict ALIGNED / ALIGNED-UNVERIFIED (n) / DRIFT. A split nobody declared prints a BIMODAL block (`proposed canonical — ratify?` or `undetermined — ask`) and writes 0 rows.

Outputs `ai/audits/<date>-align.md` and the same report as `ai/align/scan-report.md` (with a `## What to do next` list: MUST / SHOULD / OPTIONAL, each with its closer command), plus ledger rows at `detected` with `al_class`, `oracle` + `oracle_tier`, `owner`, `evidence`, `proof_class` and `detector_cmd`. Nothing else is written.

**Step 4 — Generate phased plan** (or skip the phases: `/align --from-audit ai/audits/<date>-align.md`).

```
/align-plan
```

Reads the ledger + report. Produces `ai/align/plan.md` — phases by AL class, domain, tier and dependency; regressions first, declared gates in their own phase, UI swaps grouped by page, enforcement last. Routed, pending-approval and pending-ratification rows are listed as Not phased. Cap: 12 rows/phase.

**Step 5a — Run a phase (manual flow).**

```
/align-phase 1
```

For every row in phase 1, `find-and-align`:
1. **ROUTE** — a row another pack owns moves to `routed (<fix command>)` with no commit; a generated oracle to `pending-ratification`.
2. **DETECT** — re-run the row's `detector_cmd`; aged out → `archived-pre-existing`; a rule matching 0 files halts (never "clean").
3. **DECIDE** — EQ (exact: the token's value in every theme, the wrapper's defaults, an existing catalog value), VC (visible: waits for a human `approval:`), or FN (a declared gate, proven by a test that fails first).
4. **FIX** — rule first where expressible; only the matched expression and the verb's footprint; tests, snapshots, lint configs and baselines read-only.
5. **VERIFY** — the ladder L0–L13 (`align-sweep-gate.py` plus lint / types / build / tests and the zero style diff or the approved visual diff).
6. **RECORD** — update ledger; one commit per row.

**Step 5b — OR run the fast flow (recommended for routine phases).**

```
/align-fast 1                           # one-shot phase 1: disjoint-scope waves, sweep gate per wave, auto-gate
```

Same discipline; one committer; no human-watch pauses. Heavy rows wait at `pending-review`, VC rows at `pending-approval`. Mirrors `/migration-fast` — runs ONE phase, requires `/align-scan` + `/align-plan` to have run already.

**Step 6 — Phase exit gate.**

```
/align-gate 1
```

Read-only. Runs the 17-check matrix:
1. Ledger completeness (no open row; routed / pending / parked named).
2. Gap-count parity (`gaps_closed == len(evidence)`).
3. Net-lines on structural rows ≤ 0.
4. No new symbols the oracle does not name.
5. Line-level scope — every removed line an evidence line or the verb's footprint (AL-34).
6. Re-detect zero at evidence lines.
7. One way per pattern — one before-value, one after-value (AL-33).
8. Tests locked — no test / snapshot / lint-config / baseline / oracle file; counts not down.
9. Emitted names exist (no `var(--color-dangerous)`).
10. Value round-trip per theme (`token-map.py`, ui-ux pack).
11. Non-vacuous — every rule matched ≥ 1 file.
12. Ratchet shrink-only (AL-30).
13. Proof class + VC approval.
14. Mechanical + boot green at HEAD.
15. Coverage within tolerance (default 0.5 pp).
16. Per-tier artifacts + idiom citation.
17. Oracle cited and unmodified; owner rows routed, never closed here.

Refuses on ANY check fail, and on any `NOT RUN` for rows a check applies to. Don't start phase 2 until this returns PASS (or use `/align-fast` which auto-gates).

**Step 7 — Repeat for each phase.**

```
/align-fast 2                           # next phase, fast flow
# OR
/align-phase 2                          # next phase, manual flow
/align-gate 2

... (per phase from the plan)
```

**Step 8 — Final sweep + cadence recommendations.**

```
/align-final
```

Confirms every row verified, routed or accounted for across all phases, and re-runs the gate's checks over the whole range. Optionally `--re-scan` to surface drift since the original audit. Produces `ai/align/final-report-<date>.md` with:
- Aggregate impact by AL class and proof class; rows routed to owners.
- Outstanding parked, pending-approval and pending-ratification rows.
- Recommendations: T1 rules to add with shrink-only baselines (AL-03), ratification lines, the next cadence (`/align-scan --changed` per PR, a full audit every few weeks).

#### Hard rules for align (from `align-discipline.md`)

- **Every row quotes its oracle.** A row whose quote does not resolve is dropped (AL-01); a majority is not an oracle (AL-02).
- **One row = one commit.** Bundling hides regressions.
- **Closure-verb vocabulary is closed (21 verbs).** No new abstractions; functional verbs (`add-gate`, `rename`, …) USE declared idioms — never invent.
- **Net-lines ≤ 0 for structural rows.** Functional adds cite the declared idiom.
- **EQ is a zero diff; VC needs a human approval; FN needs a failing-first test.** An agent never fills `approval:`.
- **Tests, snapshots, lint configs and baselines are read-only** in an align commit.
- **Route, do not absorb.** Security, performance, data and quality rows go to their owners' fix commands.
- **Re-detect after every fix.** Gap-count parity (`gaps_in == gaps_closed`) mandatory; a rule that matched 0 files is `NOT RUN`, not clean.
- **Oracle stays read-only.** Conventions, ADRs and lint configs change via `/setup-project --refine` or an ADR, not in an align fix.
- **Heavy-tier rows reviewed before merge** (`reviewer_approval: <name>@<iso>`).

### Plan-only mode (any command)

`--plan` is universal — it works on `/setup-project` AND every generated command (`/add-feature`, `/fix-bug`, `/add-module`, etc.).

```
/add-feature subscription-billing --plan
```

What it does:
1. Runs phases 1-3 (Understand / Organize / Retrieve).
2. Phase 3.5 expands the mini-plan into a full structured plan.
3. Writes `.claude/plans/<command>-<slug>-<YYYYMMDD-HHmm>.md`.
4. Exits BEFORE any code generation.

The plan file is the canonical handoff artifact. Execute it in-place with `/execute-plan` (Claude-native; executor sub-agents default to Sonnet, pairing with an Opus planning pass), or hand it to OpenCode / Cursor / Aider / a human:

```
/execute-plan .claude/plans/add-feature-subscription-billing-<ts>.md
# implements the plan, then auto-runs /verify-plan
```

To audit drift independently (or after a non-Claude tool implemented it):

```
/verify-plan .claude/plans/add-feature-subscription-billing-<ts>.md
```

Audits drift between the plan and the final implementation.

---

## Hard rules summary

The 10 highest-leverage rules. Full table at `templates/governance/hard-rules.md` (A01–A36 always, N01–N20 never).

| Rank | ID  | Rule                                                                  |
|------|-----|-----------------------------------------------------------------------|
| 1    | A04 | Respect existing user-authored content; never overwrite without confirm |
| 2    | A11 | COPY-mode tracks: copy packs verbatim (no LLM rewrite)                |
| 3    | A15 | Adapt to detected conventions; cite project specifics, not generic    |
| 4    | A19 | Always ship the five foundational `repo-baseline` rules               |
| 5    | A02 | Real content. No placeholders                                         |
| 6    | N15 | Do NOT ship generic `ai/conventions.md` when a real codebase exists   |
| 7    | A12 | AUTHOR-mode: cite only symbols traceable to extraction file           |
| 8    | A29 | Architectural agents inject `ai/failures/_index.md` in pre-flight     |
| 9    | A16 | Map every new file to a defined home in `ai/modules.md` BEFORE writing |
| 10   | N17 | Never REFRESH without backup unless `--no-backup` AND user confirmed  |

---

## Where things live

| What                              | Path                                                              |
|-----------------------------------|-------------------------------------------------------------------|
| Command files (this repo)          | `commands/`                                                       |
| Phase files                        | `templates/phases/`                                               |
| Hard rules                         | `templates/governance/hard-rules.md`                              |
| Decision engine                    | `templates/decision-engine.md`                                    |
| Idempotency contract               | `templates/idempotency.md`                                        |
| Track plugins                      | `templates/tracks/<name>/`                                        |
| Pack content (rules/agents/skills) | `templates/packs/<name>/`                                         |
| Domain (technical signal) packs    | `templates/domains/<signal>/`                                     |
| Business-domain content            | `templates/business-domains/<domain>/`                            |
| Tool-adapter contracts             | `templates/tool-adapters/<tool>/`                                 |
| Capabilities (cross-cutting)       | `templates/capabilities/`                                         |
| Migrations (setup-project schema)  | `templates/migrations/`                                           |
| Workflow scripts                   | `scripts/`                                                        |
| Baseline hooks (installed per repo) | `templates/repo-baseline/.claude/hooks/`, wired in `templates/repo-baseline/.claude/settings.json` |
| Card run record format             | `templates/snippets/card-run-record.md` (record in a project: `ops-local/refine/<card-key>/`; stamps: `ai/runs/<run_id>/reviews/`) |
| Tests + fixtures                   | `tests/setup-project/`                                            |
| Archived monolith                  | `.archive/setup-project.M1.monolith.md`                           |
| Sync state (machine)               | `~/.claude/commands/`, `~/.claude/templates/` (symlinks)          |
| Per-machine override               | `~/.claude/settings.local.json` (NEVER touched by sync)           |

---

## See also

- `README.md` — the elevator pitch + sync workflow.
- `CHANGELOG.md` — milestone history (M1 through current).
- `docs/setup-project-cheatsheet.md` — older one-page cheat sheet.
- `templates/quick-start.md` — flag table that's loaded by the orchestrator at runtime (this file is the user-facing version of the same content).
