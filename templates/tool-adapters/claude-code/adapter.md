# Claude Code adapter

**Tool:** Anthropic's Claude Code CLI.
**Docs:** https://code.claude.com/docs/en/overview
**Capabilities:** R, A, S, C, H, N — everything.

This adapter is the **canonical source**. Other adapters derive from what this one produces.

## Target files

```
repo-root/
├── CLAUDE.md                          # Root-level project instructions (superset of AGENTS.md)
└── .claude/
    ├── settings.json                  # Permissions + hook wiring
    ├── agents/*.md                    # Specialized personas (with opus/sonnet/haiku frontmatter)
    ├── skills/<name>/SKILL.md         # Scripted procedures
    ├── commands/*.md                  # Slash commands
    ├── rules/*.md                     # Prose rules / guardrails
    └── hooks/*.sh                     # Shell scripts (PreToolUse/PostToolUse/Stop/SessionStart)

# AGENTS.md is written by the codex adapter (delegated). See codex/adapter.md.
```

## File formats

### `CLAUDE.md` (root)
Plain markdown. Top-level project conventions, architecture pointers, "Read before edit" rules. Loaded into every Claude Code session automatically.

### `.claude/agents/*.md`
Markdown with YAML frontmatter:
```yaml
---
name: agent-name
description: One-line description shown in agent picker
tools: All tools                       # or: Bash, Read, Edit, Write, WebFetch, ...
model: opus|sonnet|haiku|inherit
---
```
Body = the agent's system prompt.

### `.claude/skills/<name>/SKILL.md`
Markdown with frontmatter:
```yaml
---
name: skill-name
description: What this skill does
---
```
Body = instructions the skill follows. Optional sibling files (`script.sh`, `template.md`) live in the skill's folder.

### `.claude/commands/*.md`
Markdown. The command name is the filename (minus `.md`). Body = prompt template Claude executes when user types `/<name>`. Can reference `$ARGUMENTS` placeholder.

### `.claude/rules/*.md`
Plain markdown. Rules are project conventions Claude consults when editing code. Naming: kebab-case. Grouped by concern (e.g. `tenant-safety.md`, `cache.md`, `dtos-mappers.md`).

### `.claude/hooks/*.sh`
POSIX shell. Must be executable. Common hooks:
- `post-edit-check.sh` / `format-on-save.sh` / `auto-test.sh` — run after Edit/Write/MultiEdit (lint/typecheck, format, run matching test; `auto-test` is opt-in via `.claude/.auto-test`).
- `record-edit.sh` — PostToolUse (Edit/Write/MultiEdit): records a file this session edited in another git worktree of the repository (`$TMPDIR/claude-edit-roots/<session_id>`, via `_edit-root.sh`), after the edit happened, so `verify-gate.sh` gates that worktree at Stop. Says nothing and blocks nothing; its own file so a customised `post-edit-check.sh` cannot drop it.
- `pre-edit-guard.sh` — blocks edits to sensitive/generated/binary paths (.env, keys/certs, lock files, `*.gen.*`/`*.min.*`, build output, hook scripts).
- `secret-scan.sh` — blocks writes that introduce credentials (keys, tokens, connection strings).
- `module-boundaries.sh` — blocks an edit whose new import crosses a boundary declared in `ai/modules.md` (`A MUST NOT import from B`, `A MAY import from B only via <facade>`). Reads the incoming edit; TS/JS, Vue/Svelte, Python and Dart; silent when no boundary is declared.
- `inject-path-rules.sh` — context-only; injects a `paths:`-scoped rule from `.claude/rules/` when an edit touches a file it governs (once/session).
- `inject-blast-radius.sh` — context-only; when an edit touches a file with >=5 direct importers, injects the dependent count, the per-hop shape and the direct importers from `.claude/_graph.json` (once per file per session).
- `guard-destructive.sh` — second-layer block on destructive bash (protected-branch/force push, `rm -rf`, DB drops, `curl|sh`, `dd`/`mkfs`).
- `guard-irreversible.sh` — PreToolUse on Bash, the H3 gate: asks the human (`permissionDecision: "ask"`, which auto mode also shows) before an irreversible remote step — IaC apply/destroy, kubectl/helm mutations, cloud CLI create/delete/update, production deploys, migrations against a non-local database, release-tag pushes; denies with prompts off (bypassPermissions/dontAsk) or inside a subagent; plan/diff/dry-run/read-only pass. guard-destructive keeps local and git-history destruction. Opt out: `.claude/.no-guard-irreversible`.
- `test-lane.sh` — blocks a full-suite or e2e bash run (`npm test`, `pytest`, `go test ./...`, `playwright test`) not sent through `.claude/hooks/test-lane.sh run '<cmd>'`, which queues it in a machine-wide lane (`CLAUDE_TEST_LANE_SLOTS`, default 1); one named test file, type-check and lint pass. `verify-gate.sh` accepts a green lane run on the same tree instead of repeating it; opt out with `.claude/.no-test-lane`.
- `session-start.sh` — one-time briefing on session open; `notify.sh` — OS notification on Notification event.
- `update-session-log.sh` / `verify-gate.sh` — Stop hooks: session summary, and the verify gate, which runs `.claude/scripts/gate-check.py --local` (G0 acceptance lock, G1 tests + the verifier's verdict, G2 integrity + oracles, G3 secrets, G7 lint / typecheck / standards / reviews, G15 provenance; modes in `.claude/gates.json`) and blocks on a block-mode FAIL.
- `test-lock.sh` — PreToolUse (Edit/Write/MultiEdit + Bash): denies edits to a run's locked acceptance contract and its tests (`.claude/locks/<run>.json`) unless a human reopened the lock for the editing agent, denies `lock-acceptance.sh --reopen` from a session (a prompt instead only with `.claude/.test-lock-ask`), keeps hook-written records out of reach, and logs who edited what (`.claude/evidence/edits.jsonl`). Opt out: `.claude/.no-test-lock`.
- `judge-bash-guard.sh` — PreToolUse (Bash, Read/Grep/Glob, Agent/Task): for the `verifier` judge only (agent_type from the hook input) — tests, scanners and localhost probes, no repository or git writes, no builder narrative; and brief-lint on every dispatch to it. Opt out: `.claude/.no-judge-guard`.
- `card-record-gate.sh` — PreToolUse (Bash, `mcp__.*`): Refuses `gh pr create` and the tracker's move to the review list for a `/task` card whose run record does not hold, running `requirements-check.py --record-only` bound to the hook input's `session_id` / `transcript_path` — every reviewer stamp must come from this session, read without `CLAUDE_CONFIG_DIR` from the environment; a stale check (before record 8) blocks. Opt out: `.claude/.no-card-record-gate`.
- `persist-verdict.sh` / `persist-review.sh` — SubagentStop: validate the verifier's / a reviewer's final JSON against `.claude/schemas/`, stamp signer (hook input), authors (edit log) and scope (git), write `ai/runs/<run>/verdict.json` / `reviews/*.json`; exit 2 sends a malformed or proof-less record back to the agent.
- `artifact-ownership.sh` — PreToolUse (Edit/Write/MultiEdit, after `test-lock.sh`): one writer per run artifact (`.claude/scripts/ownership-guard.py`): a known role writes only its own paths, a judge writes nothing, other agents never write a run's role-owned files or holdouts; while an open run is T2/T3 the main session dispatches the owner instead of writing `requirements.md` / `design.md` / `acceptance.json`, and in P6 dispatches the implementer instead of editing source. Opt out: `.claude/.no-artifact-ownership`.
- `precompact-handoff.sh` — PreCompact: writes `ai/runs/<run>/handoff.json` for each open run (intent, tier, phase, next step, ledger Open/Plan lines, files changed) and prints a short preserve-brief for the summariser; always exits 0, since a blocking exit would stop the compaction. Manual: `python3 .claude/scripts/run-handoff.py write </dev/null` before compacting; `session-start.sh` re-prints it on source `compact`. Opt out: `.claude/.no-precompact-handoff`.

### `.claude/settings.json`
JSON. Schema:
```json
{
  "hooks": { "PostToolUse": [...], "PreToolUse": [...], "Stop": [...], "SessionStart": [...] },
  "permissions": { "allow": [...], "deny": [...] }
}
```

## Translation recipe

This adapter **originates** content — it doesn't translate from elsewhere. Other adapters translate FROM `.claude/` outputs.

Generator logic:
1. From `/setup-project` pack selection → copy matching files from `~/.claude/templates/packs/<track>/` into `.claude/`.
2. From detected domain signals → copy `~/.claude/templates/domains/<signal>/` into `.claude/`.
3. From codebase profile → inject real paths into generic agent/rule prose (see main command Phase 2.3 "reference-path injection").
4. Merge baseline from `~/.claude/templates/repo-baseline/.claude/` (hooks + settings.json).
5. Write `CLAUDE.md` from CLAUDE.md template + stack detection.
6. **`AGENTS.md` is owned by the codex adapter, not this one.** Phase 4.8 ordering runs `claude-code` first (this adapter), then `codex` second — codex reads the just-written `CLAUDE.md` + `.claude/` outputs and produces the compacted universal `AGENTS.md`. This adapter does NOT write `AGENTS.md` directly. See `codex/adapter.md`.

## Idempotency

Re-running: each file has a generator-owned top region (ended by `<!-- GENERATOR END -->`). Below that marker, user edits are preserved. Above it, regenerated fresh.

Files that are 100% user-owned once created: all `ai/decisions/*.md`, `ai/status.md`, `ai/dynamic/*`.

## Known gotchas

- `.claude/hooks/*.sh` must be `chmod +x` after copy.
- `settings.json` can't be partially merged by most editors — always full-file overwrite from baseline, then append user's custom entries at the specific slots.
- `CLAUDE.md` is auto-loaded on session start — keep it under 200 lines or it burns context.
- **Agent model cost watch**: `model: opus` costs ~5× more per invocation than `sonnet` and ~25× more than `haiku`. Default policy:
  - `opus` — reserve for reasoning-heavy roles only (architect, security-auditor, schema-architect, distributed-systems-architect).
  - `sonnet` — default for reviewers and most domain agents.
  - `haiku` — short-loop reactive helpers (linters, formatters, doc-syncers).
  - When `model:` is missing, the agent inherits the session model — usually fine for general-purpose roles.
  - Phase 5 emits a warning when more than 5 agents in one project carry `model: opus`. Audit the list against the policy above.

## Sample output

`CLAUDE.md` starts with:
```markdown
# <Project Name> — Project Rules

## #1 Rule: Read Before You Write
...

## AI Knowledge Base
**MANDATORY**: Before performing any task, consult the `ai/` knowledge base:
- `ai/README.md` — Navigation index
- `ai/status.md` — Current state + roadmap
- `ai/references/models.md` — Which tools route to which models
...
```

`.claude/agents/backend-reviewer.md`:
```markdown
---
name: backend-reviewer
description: Reviews backend code against project patterns
tools: All tools
model: sonnet
---

You are the backend reviewer for <Project>. The project uses <stack> ...
```

## Full artifact translation

Claude Code is the source of truth — no translation needed. All 4 artifact types (commands, agents, skills, hooks) are native. Other adapters consume THIS adapter's outputs:

- Rules (`.claude/rules/*.md`) → translated to every tool's native rule format. **Path-scoped rules** (those carrying `paths:` frontmatter, e.g. `migration-safety.md`) are authoritative about their own scope — the translator copies their `paths:` globs **verbatim** into the tool's native glob field rather than re-inferring:
  - Native glob-rules → map `paths:` directly: **Cursor** `globs:`, **Windsurf** `activation_mode: glob` + `globs:`, **Continue** `globs:`, **Copilot** `applyTo:`.
  - Native hooks but no glob-rules → **Qwen / Kimi**: port `inject-path-rules.sh` into the tool's hook block to gain path-scoping their rules can't express (verify the tool honours PreToolUse `additionalContext`; else fall back to global).
  - Neither → **Aider / OpenCode / Cline / Codex / Gemini**: a `paths:` rule degrades to always-apply (Aider `CONVENTIONS.md`, OpenCode `instructions` array, etc.) with a one-line gap disclosure that per-file scoping isn't available.
- Commands (`.claude/commands/*.md`) → translated to OpenCode commands, Cursor `command-*.mdc`, Continue `prompts:`, Copilot `.github/prompts/*.prompt.md`, Cline/Windsurf/Codex/Gemini sections, Aider `CONVENTIONS.md` sections. (Baseline commands `/ship`, `/catchup`, `/fix-bug` are ordinary commands — they translate the same way, no special handling.)
- Agents (`.claude/agents/*.md`) → translated to named prompts with "Act as" framing everywhere except Claude Code.
- Skills (`.claude/skills/<name>/SKILL.md`) → free for OpenCode (reads `~/.claude/skills/` globally); translated to named prompts/procedures for others.
- Hooks (`.claude/hooks/*.sh`) → **now translated NATIVELY for most tools** (2026-07). Each maps the repo's `PreToolUse` / `PostToolUse` / `UserPromptSubmit` / `SessionStart` / `Stop` hooks to the tool's own hook config — native for Codex (`.codex/hooks.json`), Gemini + Qwen (`settings.json` `hooks`), Copilot (`.github/hooks/*.json`), Cursor (`.cursor/hooks.json`), Cline (`.clinerules/hooks/<Event>`), Windsurf (`.windsurf/hooks.json`), Kimi (`~/.kimi/config.toml`, user-level); partial (`~`) for OpenCode (TS plugins) and Aider (`lint-cmd`/`test-cmd`, post-only). The `.sh` scripts need a thin per-tool payload shim (differing event JSON, block-decision fields, timeout units). `inject-path-rules.sh` is carried via native glob-rules or a `UserPromptSubmit`/`additionalContext` hook where supported. **Only Continue** falls back to git hooks + always-apply rules. See each adapter's § Hooks + `ai/references/tool-parity.md`.

**Running order in `/setup-project` Phase 4.8**: claude-code adapter runs FIRST (produces canonical artifacts); all other adapters translate FROM these files. Never write rules/commands/agents/skills in tool-specific adapters without first writing them here.

## Cross-references

- **Template-pack authoring:** When editing commands/snippets in the Refract repo’s `templates/`, run Phase 5 checks documented in `templates/tool-adapters/_template-author-scripts.md` (`audit-stack-leakage.sh`, `audit-command-dry.sh`; canonical pointers `templates/governance/core-discipline.md`, `templates/snippets/`).
- **Migration pack — companion scripts (2026-05):** With `--include=migration`, install the **full** Refract `scripts/` bundle into `~/.claude/scripts/` (validator + `migration-doctor.sh` + `migration-reachability.sh` + `migration-detect-existing.sh` + `migrate-parallel.sh` / `parallel-fan-out.sh`), not only `validate-migration-artifacts.sh`. Canonical list: `templates/tool-adapters/_migration-pack-coverage.md` § **Companion scripts (2026-05)**.
- **Optimize pack — companion scripts (2026-05):** `/optimize` installs **`validate-optimize-artifacts.sh`**, **`optimize-parallel.sh`**, and uses **`parallel-fan-out.sh --ledger=ai/optimize/ledger.md`** (via the optimize wrapper). See `templates/tool-adapters/_optimize-pack-coverage.md`.
- **Refactor pack — companion scripts (2026-05):** `/refactor` installs **`validate-refactor-artifacts.sh`** for `ai/refactor/ledger.md`. See `templates/tool-adapters/_refactor-pack-coverage.md`.
- **Polish pack — companion scripts (2026-05):** `/polish` installs **`validate-polish-artifacts.sh`**, **`polish-parallel.sh`**, and uses **`parallel-fan-out.sh --ledger=ai/polish/ledger.md`** (via the polish wrapper). Stack-conditional evidence per `PROJECT_KIND` (frontend → `_visual-decisions.md`; backend → `_api-decisions.md`; data → `_schema-decisions.md`; mobile → `_platform-decisions.md`). Frontend rows are additionally gated by **`check_frontend_verb_vocabulary`** against the closed 19-verb **`ui-design-sweep`** set (ui-ux pack v1.1+, sibling to refactoring-sweep / api-consistency-audit / schema-consistency-audit). See `templates/tool-adapters/_polish-pack-coverage.md` + `templates/tool-adapters/_ui-ux-pack-coverage.md`.
- **Align pack — companion scripts (2026-05):** `/align` installs **`validate-align-artifacts.sh`**, **`align-parallel.sh`**, and uses **`parallel-fan-out.sh --ledger=ai/align/ledger.md`** (via the align wrapper). See `templates/tool-adapters/_align-pack-coverage.md`.
- **Audit pack — companion scripts (2026-05):** `/audit` artifacts live under `ai/audit/**` (`plan.md`, `progress.md`, per-axis subfiles `_arch.md` / `_quality.md` / `_security.md` / `_db.md` / `_perf.md` / `_scale.md` / `_infra.md` / `_observability.md`, `final-report.md`, `assessment.md`). **Three output modes**: default (execute), `--plan-only` (ranked fix-plan in `plan.md` — executor handoff), `--assess` (8-section senior-engineer narrative in `assessment.md` — what's good / improve / unify / extract / simplify / redesign / remove / optimize — reader handoff). Validator **`validate-audit-artifacts.sh`** ships in `scripts/` — halts on hand-waves (`etc.`, `would be slow`, `at scale this is bad`) and requires P0 findings to cite a target-RPS failure mode (`check_no_handwaves_audit_plan` + `check_p0_failure_mode_cited`; `--strict` adds `<file:line>` citation enforcement on P0/P1/P2). Dispatches existing pack scripts internally (`validate-optimize-artifacts.sh`, `validate-align-artifacts.sh`, `validate-polish-artifacts.sh`) for the architecture / SOLID / clean-code / API-consistency axes; security + DB + scale axes use their respective pack agents and skills directly. See `commands/audit.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **Unify-surfaces pack — companion scripts (2026-05):** `/unify-surfaces` (frontend-only, sibling to `/polish`) artifacts live under `ai/unify-surfaces/**` (`progress.md`, per-category inventory, canonical-wrapper decision evidence, `final-report.md`). Validator **`validate-unify-surfaces-artifacts.sh`** is **planned** — will check per-category inventory completeness, canonical-wrapper decision citations, idioms-update co-commit (`_extracted-idioms.md § Wrappers` updated in same commit), `Reuse-Before-Create` enforcement (extracting a duplicate where a shared wrapper exists fails). 7 default categories: tables / forms / headers / tabs / filters / buttons / validation. Validation is a 3-part pipeline (composable + components + API-error mapper), not a single wrapper. Halts on `PROJECT_KIND` not in `frontend-* / mobile-web / mobile-rn` with redirect to `/polish`. See `commands/unify-surfaces.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **`/upgrade-dep` (dependency / framework / runtime upgrade, any ecosystem, 2026-09):** one bounded version span under ONE app — not a V1→V2 port (`/migrate`) and not a staleness report (`/dependency-vuln-check`). A translation MUST preserve four things or it is not this command: (1) **cite-or-halt on the vendor's breaking-change source** for the exact span — a major upgraded from recollection is the defect the halt exists for; (2) the **parity oracle is pinned and its baseline captured BEFORE the first edit**, chosen by `PROJECT_KIND` (suite + boot + route inventory + contract diff for `backend-*`; typecheck + build + route-mount sweep for `frontend-*` / `mobile-web`; **both** platform targets building for `mobile-rn` / `mobile-native` (Flutter and the native toolchains alike); exported-symbol diff for a library) — a project with no oracle gets the cheapest one committed first, never a silent pass; (3) **staged commits, never mixed** — manifest+lock, then the codemod's output verbatim and alone, then one commit per breaking-change item, then config re-shaping, so `git revert <codemod-sha>` stays a real rollback; (4) **majors one at a time** and, for a runtime-class upgrade, every in-repo pin (version file, manifest constraint, Dockerfile `FROM`, CI matrix, deploy runtime) moves in the same run or the run halts — a pin outside the repo is named under `Risks:`, never dropped. No ledger, no `progress.md`: it is one-shot. The run closes with the mandatory `Not validated:` / `Risks:` / `Revert:` block plus paste-ready next steps; **no `validate-*-artifacts.sh` ships for it** — the contract is carried by the command's own halt conditions, so an adapter must not claim a script gate it does not have. Surface it through the same native path this adapter already uses for `/migrate`. The run is shell-heavy (package manager, codemod, oracle); where this tool gates shell execution, document that seam rather than reporting an upgrade that never ran. See `commands/upgrade-dep.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **Orchestration / validator sync:** **`templates/tool-adapters/_orchestration-sync.md`** — discipline paths (`ai/migrate/progress.md`), optimize oracle fallbacks, align 21-verb closure vocabulary, polish validator env (`QUIET=1`; no `--strict` CLI), refactor hook paths.
- **`/task` integration (MCP-backed):** provider-agnostic task executor — Trello / Jira / Linear / GitHub Issue → fetch → normalize → dispatch → write-back (in-progress → comment → review/done). This tool surfaces it as `.claude/commands/task.md` (native slash command); needs a task-provider MCP from `scripts/detect-mcp.sh` (gated on the repo's own `.env` creds). It routes execution via `/do` (native). Canonical recipe + per-tool matrix: `templates/tool-adapters/_task-integration-coverage.md`; lifecycle: `commands/task.md`; providers: `templates/integrations/task-providers.md`.
- **`/delegate` (cross-tool dispatch, CLI-backed):** hand ONE bounded task to a **different** AI coding CLI running as a separate process against this tree, then review the diff and commit it yourself — the relay never commits. This tool surfaces it as `.claude/commands/delegate.md` (native slash command) and is the source of truth — `/delegate` ships here; `scripts/delegate-relay.sh` must be installed into `~/.claude/scripts/` alongside the validators, or the translated command is a document rather than a command. As an **implementer** it is `claude` (brief on stdin, read-only `--permission-mode plan`, resume `--resume`) — but dispatching to `claude` from Claude Code is the **self-dispatch no-op**: same vendor, same model family, same blind spots, so pick a different implementer. Read-only is a tri-state tripwire (`enforced` / `unverified` / `unenforceable`, with `readOnly.violation` free to stay `null`), never a guarantee — rounding it to "read-only ✓" is the one failure the command exists to prevent. Canonical recipe + per-tool matrix: `templates/tool-adapters/_delegate-integration-coverage.md`; contract: `commands/delegate.md`; relay: `scripts/delegate-relay.sh`.
- **Project-memory recall (`/recall` + `recall-inject.sh`):** BM25 retrieval over this project's existing `ai/` memory — the `ai/dynamic/` sinks, the don't-retry catalog at `ai/failures/_index.md`, promoted ADRs / patterns / conventions, and the archives. Adds no sink and stores nothing; every row is a **POINTER** (`path:line`), never a paraphrase. Two halves that rank tools differently: the `/recall` command a human invokes, and the opt-in (`touch .claude/.recall`) prompt-time hook that surfaces the same memory unasked. **Source of truth for both halves.** `.claude/commands/recall.md` (learning pack) runs the engine; `.claude/hooks/recall-inject.sh` is wired to `UserPromptSubmit` in `.claude/settings.json` and emits `hookSpecificOutput.additionalContext` — the envelope every other adapter's shim is measured against. Derived cache at `.claude/_memory-index.json` (gitignored by the Phase 4.0 block, never committed); per-session dedup keys on the payload's `session_id`. Canonical recipe + per-tool matrix: `templates/tool-adapters/_memory-recall-coverage.md`; command: `templates/packs/learning/commands/recall.md`; hook: `templates/repo-baseline/.claude/hooks/recall-inject.sh`; engine: `scripts/pack-search.py --catalog=memory` + `scripts/gen-memory-catalog.py` (**install the pair into `~/.claude/scripts/` — same directory, or the hook silently no-ops**).
- **Actionable next steps — universal report contract (2026-05):** Every report-producing command (`/optimize`, `/polish`, `/align`, `/migrate`, `/refactor`, `/audit`, `/unify-surfaces`) ends its `final-report.md` with a `## Actionable next steps` section per **`templates/snippets/actionable-next-steps.md`** — paste-ready commands with comment + exact path / `--scope=<path>` / `--focus=<verb>`. The **`check_actionable_next_steps`** function (in all 5 `validate-*-artifacts.sh`) halts when the section is missing OR when a command line is prose-not-args. Native hooks invoke the validators on edits under `ai/{optimize,polish,align,migration,refactor}/**`.
- `~/.claude/templates/packs/` — the pack catalog this adapter pulls from.
- `~/.claude/templates/repo-baseline/.claude/` — baseline hooks + settings.
- `~/.claude/commands/setup-project.md` — the orchestrator that invokes this adapter.
- `ai/references/tool-parity.md` — what other adapters can/can't replicate.
