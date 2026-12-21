# Codex / AGENTS.md adapter

**Tool:** OpenAI Codex CLI + the cross-tool `AGENTS.md` standard.
**Docs:** https://developers.openai.com/codex/guides/agents-md | https://agents.md
**Capabilities:** R, partial A (conventions), N (nested AGENTS.md), **S (native Agent Skills at `.agents/skills/<name>/SKILL.md`)**, **H (native lifecycle hooks — `.codex/hooks.json` / `[hooks]` in `config.toml`; ten events incl. PreToolUse / PostToolUse / UserPromptSubmit / SessionStart / Stop; `/hooks` trust model)** — no user-extensible slash commands (built-in slash set is closed: `/model`, `/permissions`, `/compact`, etc.).

> **Agent Skills correction (2026-05; first sourced 2026-08-21)**: prior versions of this adapter claimed Codex had "no executable primitive." That was wrong. Codex builds on the **open agent skills standard** (agentskills.io) — "A skill is a directory with a `SKILL.md` file plus optional scripts and references." Discovery precedence is `$CWD/.agents/skills` → `$CWD/../.agents/skills` → `$REPO_ROOT/.agents/skills` → `$HOME/.agents/skills` (user) → `/etc/codex/skills` (admin) → skills bundled with Codex. Skills are invoked by `$`-mention in the Codex CLI, or auto-selected when the description matches. Action commands like `/optimize` translate to **Agent Skills**, not to imperative-prose-only AGENTS.md sections. The AGENTS.md fallback remains for tools that consume `AGENTS.md` but lack the skills standard.
>
> **Source** (this paragraph only): <https://developers.openai.com/codex/skills>, which 308-redirects to <https://learn.chatgpt.com/docs/build-skills>; fetched 2026-08-21. It was added to `_version.json` `docs_urls` because **neither original URL supports this claim** — `https://agents.md` and the AGENTS.md guide both cover `AGENTS.md` only and mention no skills standard, so until now the claim rested on nothing fetchable. `last_verified` (2026-04-28) covers the AGENTS.md URLs and was deliberately **not** bumped: only the skills claim was re-checked here, not this adapter's full coverage, and the new URL carries no recorded hash yet (`check-tool-versions.py` will warn until `--update` records one).

**Canonical owner of `AGENTS.md`.** This adapter writes the universal `AGENTS.md` file consumed by Codex, Cursor (fallback), Aider (via `read:`), Amp, Cline, Copilot, Windsurf, OpenCode, Gemini CLI (fallback), and any future AGENTS.md-aware tool. **The `claude-code` adapter intentionally does not write `AGENTS.md`** — it produces `CLAUDE.md` + `.claude/`, and this adapter compacts those into the cross-tool anchor. Writing AGENTS.md correctly is the single highest-leverage action across the whole adapter system.

## Target files

```
repo-root/
├── AGENTS.md                          # THE cross-tool canonical (every adapter references this)
├── AGENTS.override.md                 # Optional; takes precedence over AGENTS.md (per-machine overrides)
├── <subdir>/AGENTS.md                 # Optional; nested overrides for sub-modules
└── ~/.codex/config.toml               # Codex CLI-global config (NOT project-scoped — out of scope)
```

## File formats

### `AGENTS.md` (root)
Plain markdown. No frontmatter. Convention (per agents.md spec):
- **Managed-by marker** — first line of file MUST be the HTML comment `<!-- managed-by: codex -->`. This serves two purposes: (a) signals that this adapter owns the file (other adapters will not rewrite it; they only append cross-references in their own clearly-marked sections); (b) lets Phase 3.2 auto-detection recognize Codex as a target tool without false-positives on every project that happens to have an `AGENTS.md`.
- **Repo overview** — one paragraph: what the project is.
- **Architecture** — short structural description.
- **Key commands** — `npm run dev`, `pnpm test`, etc.
- **Conventions** — MUST / MUST NOT rules.
- **Code style** — language-specific style pointers.
- **Testing** — how to run tests.
- **Deployment** — short summary or pointer.
- **AI-tool deep links** — a final section pointing at `.claude/`, `.cursor/rules/`, etc. so users know where the depth lives.

### Nested `AGENTS.md`
Same format. Scopes to the subdirectory. Codex walks from git root down to cwd and concatenates all AGENTS.md files it finds. Useful for monorepos (e.g., `apps/<app-name>/AGENTS.md` scoped to that specific app).

### `AGENTS.override.md`
Same format. Codex reads this BEFORE `AGENTS.md` and lets its content override. Typical use: per-machine env hints, local-only instructions. Add to `.gitignore` — not committed.

## Translation recipe

`AGENTS.md` is the **compacted superset** of:
1. Project overview from `ai/README.md` intro.
2. **Discipline-enforcement block** (`templates/tool-adapters/_discipline-enforcement.md` — paste verbatim between `<!-- discipline-enforcement:start -->` / `<!-- discipline-enforcement:end -->` markers). Locks every AGENTS.md-reading tool (OpenCode, Cursor fallback, Aider, Copilot, Cline, Windsurf, Codex, Kimi) into canonical pack paths + halts. **MANDATORY when any of migration / align / optimize / polish / per-pack-audit packs are loaded** — without this block, OpenCode and other tools deviate from canonical paths (e.g. write `.claude/_v1-scan-inventory.md` instead of `ai/migration/scan-report.md`). Inject AFTER project overview, BEFORE Architecture.
3. Architecture from `ai/architecture.md` top section.
4. Conventions from `CLAUDE.md` + `.claude/rules/` summaries.
5. Commands from `package.json` scripts (detected).
6. AI-tool pointers to `.claude/`, `.cursor/rules/`, `.continue/rules/`, `.github/instructions/`, etc.

Template structure:
```markdown
<!-- managed-by: codex -->
# <Project Name>

<One-paragraph overview.>

## Architecture
<One-paragraph architecture summary.>

## Key commands
- `<install>` — install dependencies
- `<dev>` — start dev server
- `<test>` — run tests
- `<lint>` — lint
- `<build>` — build for production

## Conventions
### MUST
- <top 5-8 MUST rules>
### MUST NOT
- <top 5-8 MUST NOT rules>

## Code style
- <language>: <formatter + rules>
- Line width: <N>
- Quotes: <single/double>

## Testing
<How to run, where tests live, patterns.>

## Project structure
```
<tree fragment pointing at key folders>
```

## Deeper context
- `ai/README.md` — knowledge base navigation
- `ai/status.md` — current state + roadmap
- `ai/decisions/` — ADRs
- `ai/patterns/` — worked-example patterns
- `.claude/rules/` — detailed per-domain rules (loaded by Claude Code)
- `.cursor/rules/` — Cursor path-scoped rules
- `.github/instructions/` — Copilot path-scoped instructions

## AI-tool adapters present in this repo
<list of adapters detected by /setup-project, e.g.:>
- Claude Code (.claude/, CLAUDE.md)
- Cursor (.cursor/rules/)
- Aider (.aider.conf.yml + CONVENTIONS.md)
- Continue.dev (.continue/config.yaml)
```

## Idempotency

Generator marker above the "Deeper context" section:
```markdown
<!-- GENERATED BY claude-setup-project. User edits below persist. -->
```

User-owned section: anything below the marker. Generator overwrites above.

## Known gotchas

- **Nested AGENTS.md:** Codex walks parent directories, concatenating. If you have deep monorepo nesting, each nested AGENTS.md adds to the context on every request. Keep nested ones short.
- **`AGENTS.md` vs `AGENTS.md` casing:** standard is exactly `AGENTS.md` (uppercase). Some tools accept lowercase — don't rely on it.
- **60k+ repos** now use `AGENTS.md` (as of 2026). Consumer tools: Codex, Cursor, Aider, Copilot, Cline, Amp, Jules, Factory, Zed, Warp, goose, VS Code. Writing this file is the highest-leverage single action this adapter performs.
- `AGENTS.override.md` is Codex-specific. Other AGENTS.md consumers don't know about it. Don't rely on it for cross-tool overrides.
- Keep AGENTS.md **under 200 lines**. Anything longer bloats every request's context. Depth belongs in `.claude/rules/`, `ai/patterns/`, etc.

## Sample output (SHAPE only — values come from extraction at run time)

> Every concrete value below is a placeholder. The actual `AGENTS.md` written by `/setup-project` is filled from `.claude/_extracted-codebase.md` + `.claude/codebase-profile.md` + `.claude/_extracted-business.md` + `ai/_convention-cheatsheet.md` for THIS codebase. Never copy concrete class names / paths / library names / domain summaries from one project's adapter output into another's.

```markdown
# <project name from package.json / repo / prompt>

<one-paragraph product description from `.claude/_extracted-business.md` § Mission — actual product, actual users, actual market>

## Architecture
<one-paragraph from `.claude/codebase-profile.md` § Architecture — detected layering style + real folder names + multi-tenancy / single-tenant / etc. as found in extraction>. See `ai/architecture.md`.

## Key commands (auto-detected from manifest)
<list — extracted from package.json scripts / Makefile targets / pyproject.toml / Cargo.toml; show ONLY the scripts the project actually defines>

## Conventions (top 6-10 from `ai/_convention-cheatsheet.md` — generated for THIS project)
### MUST
- Read before edit: read the same type of file elsewhere before creating or modifying.
- <Convention 2 — generated from extraction; e.g., "Extend the project's `<RealBaseClass>` for <real responsibility>" with real values>
- <Convention 3>
- <...>

### MUST NOT
- Use `<broad-type-from-extraction — e.g. any / interface{} / dict>`.
- Use `<noisy-debug-from-extraction — e.g. console.log / print>` — use the project's `<detected logger lib>`.
- <Anti-pattern 3 from extraction>
- <...>

## Code style (from manifest + formatter config)
- Language version: <detected>; quote / trailing-comma / line-width / indent: <detected from formatter config>.
- File naming: <detected case>; class naming: <detected case>; property naming: <detected case>; DB column naming: <detected case or n/a>.

## Testing (from extraction Step 10)
- Framework: <detected>. Tests live <colocated | in test/ dir>; suffix: <detected>.
- E2E: <detected setup or "not detected">.
- Mocking discipline: <project-specific from extraction — e.g., never hit a real <external>; use the test harness for <X>>.

## Project structure (from extraction Step 4 — actual folders, not invented)
<emit a tree of the project's REAL top-level dirs as found by Phase 2; never invent folders that don't exist>

## Deeper context
- `ai/README.md`, `ai/status.md`, `ai/decisions/`, `ai/patterns/`
- `.claude/rules/` — per-domain rules (Claude Code)
- `.github/instructions/` — path-scoped rules (Copilot, if selected)

## AI-tool adapters (only list the ones THIS project's `--tools=` selected)
- Claude Code: `.claude/` + `CLAUDE.md`
- <Other adapters present in this project>
```

The brain MUST source every value above from this codebase's extraction. Inventing concrete details that aren't in the extraction is the leak failure mode Phase 5.3.5 catches.

## Full artifact translation

Codex CLI has the Open **Agent Skills** standard (`.agents/skills/<name>/SKILL.md`) plus AGENTS.md prose. Commands and skills translate to Agent Skills; agents and reference-only blocks translate to AGENTS.md sections. Other AGENTS.md-only consumers (without Agent Skills support) fall back to the imperative-prose convention.

### Commands → `.agents/skills/<name>/SKILL.md` (NATIVE — Agent Skills standard)

**Path**: `.agents/skills/<name>/SKILL.md` (repo-level — discovered by Codex automatically).
**Invocation**: three paths — (a) `/skills` picker, (b) `$<name>` mention in chat, (c) Codex auto-selects when the user's request matches the skill's `description`.
**Frontmatter**: per the Open Agent Skills spec — `name` (required, `[a-z0-9-]{1,64}`), `description` (required, 1-1024 chars). Body is the workflow prose.

```markdown
.agents/skills/optimize/SKILL.md
---
name: optimize
description: One-command code optimization — deep architectural diagnosis then tactical sweep in parallel waves. Invoke when the user asks to "optimize", "improve quality", "find tech debt", or names this skill via /skills picker / $optimize.
---

# Optimize workflow

> **EXECUTE NOW directive**: When this skill activates (via `/skills`, `$optimize`, or auto-match), do NOT summarise this document and ask the user what to do — immediately begin executing the workflow below against the scope the user named (default: whole repo).

[... workflow body inlined from .claude/commands/optimize.md ...]

## Closure verbs
[... 21-verb closure vocabulary ...]

## Output contract
Write final report to `ai/optimize/final-report.md` ending with `## Actionable next steps`.
```

**Skills list cap**: Codex caps the skills index at ~2% of context (~8K chars total across all skill `description:` fields). Keep descriptions concise — the BODY can be long, the description must be tight.

**Sub-path discovery**: `.agents/skills/<namespace>/<name>/SKILL.md` works for namespacing (e.g., `.agents/skills/migration/scan/SKILL.md`).

### Commands fallback → `## Invokable commands` section in AGENTS.md (for non-Codex AGENTS.md consumers)

For AGENTS.md consumers that do NOT implement the Agent Skills standard (rule-only tools reading AGENTS.md as prose), the adapter ALSO emits an `## Invokable commands` section with the imperative-preamble pattern. Codex itself prefers the Agent Skills path; the AGENTS.md prose is a safety net for AGENTS.md-only consumers (Aider, Gemini, Cline-pre-skills) reading the same file.

**Translation template — imperative-preamble fallback for non-Codex consumers:**

**Translation template — every translated command uses this exact shape:**

```markdown
## Invokable commands

Invoke by asking: "Please run <command>" / "/optimize <scope>" / "run the <name> procedure".

### `optimize` (action command — execute when invoked)

**Invocation phrases**: "run optimize", "optimize <scope>", "/optimize <scope>".

**EXECUTE NOW directive**:
When the user invokes this command, do NOT summarise the workflow below and
ask the user what to do. Begin executing immediately against the scope
the user named (default: whole repo). Drive the workflow to completion or
to an explicit halt; report results, not intent. Read `.claude/commands/optimize.md`
for the full body if needed; this section is a load-bearing summary.

**Workflow** (≤30-line summary from `.claude/commands/optimize.md`):

<command body — trimmed>

**Tool gating** (Codex has no per-section gates — self-gate via this line):
This is a <read-only audit | full-action edit | plan-only write> command.
<For audit-only: "Do not modify files; emit findings only.">
<For plan-only: "Write to `ai/<pack>/plan.md` only; do not edit code.">

**Output contract**: write the final report to `ai/<pack>/final-report.md`
ending with `## Actionable next steps`.

### `tenant-leak-audit` (audit-only — execute when invoked)
<same shape>
```

**Failure mode this preamble prevents**: without "EXECUTE NOW", a user typing "run optimize" in Codex gets a response like "Sure — would you like me to start with architecture or quality findings? Here's what /optimize covers..." The preamble flips that to autonomous execution. The discipline is the same as Kimi subagents' `system_prompt:` field — Codex just has no native subagent primitive to hold it, so it lives inline in AGENTS.md.

**Length discipline**: keep each command ≤30 lines to avoid bloating AGENTS.md (which is loaded on every Codex request). Full bodies stay in `.claude/commands/` — the AGENTS.md section is a summary + pointer. EXCEPT the EXECUTE NOW directive — that block is mandatory and counts toward the 30-line cap; trim the workflow summary first, never the directive.

**Codex-specific limitations**:
- No parallel dispatch — Codex executes serially. For commands that benefit from fan-out (`/optimize`, `/migrate`, `/polish`, `/align`), document that the user can drive parallel execution via `scripts/<command>-parallel.sh` (Codex spawns workers per row via `codex exec`, ledger flock coordinates).
- No headless mode for fully autonomous loops — Codex stays interactive; the user must press through approval prompts. This is a tool-level constraint, not adapter-fixable.

### Agents → `## Named personas` section

```markdown
## Named personas

Invoke by asking: "Act as the <name> agent".

### backend-reviewer
**Persona**: <agent body — trimmed to ~20 lines>
**Scope**: <from agent frontmatter>
**When to use**: code review on backend changes.

### tenant-isolation-reviewer
...
```

### Skills → `## Named procedures` section

```markdown
## Named procedures

### module-scaffold
<body — trimmed>
Shell scripts at `.claude/skills/module-scaffold/` — user runs manually.
```

### Hooks — `.claude/hooks/*.sh` → `.codex/hooks.json` (NATIVE — Codex lifecycle hooks)

> **Codex hooks correction (2026-07)**: prior versions of this adapter claimed Codex had "no hooks" and routed guardrails to a prose `## Driver-dependent safety` table + git hooks. **That is stale.** Codex CLI now ships a full Claude-Code-parity lifecycle-hook system. The repo's `.claude/hooks/*.sh` map to native Codex hook events — the git-hook fallback is now only for the residue that has no event.

**Native support:** full ✓ — Codex fires ten lifecycle events with a Claude-Code-shaped `{matcher, hooks:[{type:"command", command, timeout}]}` schema and a `deny`/`block` decision contract equivalent to Claude's.

**Native mechanism:** `<repo>/.codex/hooks.json` (project) **or** a `[hooks]` section in `<repo>/.codex/config.toml`; user-level `~/.codex/hooks.json` / `~/.codex/config.toml`; plugin-bundled `hooks/hooks.json`. Events: **SessionStart**, **SubagentStart**, **PreToolUse**, **PermissionRequest**, **PostToolUse**, **PreCompact**, **PostCompact**, **UserPromptSubmit**, **SubagentStop**, **Stop**. Hooks read a JSON event payload on stdin and emit a JSON decision on stdout.

**Translation of the repo's hooks** (`templates/repo-baseline/.claude/hooks/`):

| Claude Code hook | Codex native event | Wiring |
|---|---|---|
| `guard-destructive.sh` + `pre-edit-guard.sh` + `secret-scan.sh` | **PreToolUse** (`matcher: "Bash|apply_patch"`) | emit `hookSpecificOutput.permissionDecision: "deny"` to block a destructive shell / protected-path edit / secret leak before it runs |
| `guard-irreversible.sh` | **PreToolUse** (`matcher: "Bash"`) | the H3 gate: an irreversible remote step (IaC apply/destroy, kubectl/helm mutations, cloud CLI create/delete/update, production deploys, migrations against a non-local database, release-tag pushes) waits for a human; plan/diff/dry-run/read-only and local steps pass; emit `permissionDecision: "ask"` where honoured, else `"deny"` with the reason |
| `test-lane.sh` | **PreToolUse** (`matcher: "Bash"`) | emit `hookSpecificOutput.permissionDecision: "deny"` on a full-suite or e2e command (`npm test`, `pytest`, `go test ./...`), with the script's `test-lane.sh run '<cmd>'` re-run line as the reason; light runs (one test file, type-check, lint) pass. The lane is per machine, so a Codex suite queues behind a Claude or Cursor one |
| `module-boundaries.sh` | **PreToolUse** (`matcher: "apply_patch"`) | emit `hookSpecificOutput.permissionDecision: "deny"` when the patch adds an import that crosses a boundary declared in `ai/modules.md`; the shim must hand the script the patch **body**, not just the path — it inspects the pending edit, never the file on disk |
| `post-edit-check.sh` + `format-on-save.sh` + `auto-test.sh` | **PostToolUse** (`matcher: "apply_patch"`) | run lint/format/test after an edit; emit `decision: "block"` with `reason` to feed a failure back into the turn |
| `record-edit.sh` | **not needed** | it only writes down, per Claude Code `session_id`, a file edited in another git worktree so `verify-gate.sh` can gate that worktree at Stop; a tool without session ids gates the checkout it runs in |
| `inject-path-rules.sh` | **UserPromptSubmit** (or **SessionStart**) → `hookSpecificOutput.additionalContext` | Codex has no path-scoped rules primitive; inject the relevant `.claude/rules/*` for the touched paths as additional context |
| `inject-blast-radius.sh` | **PreToolUse** → `hookSpecificOutput.additionalContext` | Must be per-edit: the payload is computed from `.claude/_graph.json` for the file being touched. A SessionStart injection cannot substitute — at session start the file is not yet known. |
| `notify.sh` | **Stop** / **Notification** | turn-complete notification |
| `session-start.sh` | **SessionStart** (`matcher: "startup|resume"`) → `additionalContext` | surface `ai/status.md` / current phase at session open |
| `update-session-log.sh` | **Stop** | append to `ai/dynamic/session-log.md` when a turn completes |
| `verify-gate.sh` | **Stop** | `decision: "block"` with the FAIL lines as `reason`; the turn continues instead of declaring success — runs `.claude/scripts/gate-check.py --local` — the deterministic gates, not just tests: G0 acceptance lock, G1 tests + the verifier's verdict, G2 test integrity + oracles, G3 secrets, G7 lint / typecheck / standards / reviews, G15 provenance; modes in `.claude/gates.json`, records in `.claude/evidence/` |
| `test-lock.sh` | **PreToolUse** (`matcher` on the edit and shell tools) | deny edits to the locked acceptance contract and its tests (`.claude/locks/<run>.json`) and to hook-written records; deny `lock-acceptance.sh --reopen` from a session (ask only with `.claude/.test-lock-ask`); `gate-check.py` G0 re-hashes the locked files at the end and in CI either way |
| `judge-bash-guard.sh` | **PreToolUse** | only where the payload identifies the subagent — the `verifier` judge runs tests / scanners / localhost probes only, and a dispatch to it carries paths and a mode, never the builder's narrative; keyed on the payload's agent identity |
| `card-record-gate.sh` | **not replicable** | the stamps it checks are Claude Code's own subagent transcripts, which this tool does not write — refuses `gh pr create` and the tracker's move to the review list for a `/task` card whose run record does not hold, running `requirements-check.py --record-only` bound to the hook input's `session_id` / `transcript_path`; run `requirements-check.py <record> --record-only` by hand before the PR |
| `persist-verdict.sh` + `persist-review.sh` | **SubagentStop** | pipe the subagent's final message to `.claude/scripts/refract_records.py` — validate the judge's / reviewer's final JSON against `.claude/schemas/`, stamp signer + scope, write `ai/runs/<run>/verdict.json` / `reviews/*.json`; absent, `gate-check.py` reports the verdict missing, never passed |
| `artifact-ownership.sh` | **PreToolUse** (`matcher` on the edit tools) | main-session rules always; per-role rules only where the payload identifies the subagent — one writer per run artifact (`.claude/scripts/ownership-guard.py`): a known role writes only its own paths, a judge writes nothing, other agents never write a run's role-owned files or holdouts; while an open run is T2/T3 the main session dispatches the owner instead of writing `requirements.md` / `design.md` / `acceptance.json`, and in P6 dispatches the implementer instead of editing source |
| `precompact-handoff.sh` | **no compaction event relied on** | manual fallback — writes `ai/runs/<run>/handoff.json` for each open run (intent, tier, phase, next step, ledger Open/Plan lines, files changed) and prints a short preserve-brief for the summariser; always exits 0, since a blocking exit would stop the compaction. Manual fallback anywhere: `python3 .claude/scripts/run-handoff.py write </dev/null` before compacting |

All map **natively** — no `.husky/` fallback needed for Codex-driven sessions. Keep the git pre-commit hook only as defence-in-depth for non-hook-aware drivers.

```json
// .codex/hooks.json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Bash|apply_patch",
        "hooks": [{ "type": "command", "command": ".claude/hooks/pre-edit-guard.sh", "timeout": 30 }] }
    ],
    "PostToolUse": [
      { "matcher": "apply_patch",
        "hooks": [{ "type": "command", "command": ".claude/hooks/post-edit-check.sh", "timeout": 120 }] }
    ],
    "SessionStart": [
      { "matcher": "startup|resume",
        "hooks": [{ "type": "command", "command": ".claude/hooks/session-start.sh", "timeout": 15 }] }
    ]
  }
}
```

**Caveats:**
- **Trust model** — non-managed hooks require explicit review: run `/hooks` to inspect and trust definitions. Codex tracks trust against a hook **hash**, so editing a script forces re-review, and project-local hooks load only once the `.codex/` layer is trusted. `--dangerously-bypass-hook-trust` exists for one-off automation; `[features] hooks = false` disables globally; `allow_managed_hooks_only = true` locks to a managed dir.
- **Payload-schema adaptation required** — the repo's shell scripts are written against Claude Code's stdin/stdout JSON. Codex's schema differs: `tool_name` values are `Bash` / `apply_patch` / `mcp__*` (not `Edit`/`Write`), block output is `permissionDecision: "deny"` (PreToolUse) or `decision: "block"` (PostToolUse), and context injection is `hookSpecificOutput.additionalContext`. Each script needs a thin adapter shim mapping Codex fields ↔ its existing logic before it will gate correctly.
- **Serial execution** — Codex runs hooks (and everything else) serially; long PostToolUse test runs block the turn.

**Source:** https://developers.openai.com/codex/hooks (redirects to https://learn.chatgpt.com/docs/hooks).

### AGENTS.md bloat watch

When all 4 artifact types translate to AGENTS.md, the file can grow past 500 lines. Rules:
- Keep each artifact section ≤30 lines.
- For more than 5 commands / 5 agents / 5 skills, split into nested `AGENTS.md` in subfolders (Codex walks down) OR keep the bulk in `.claude/` and use AGENTS.md as a catalog-with-pointers ("Full definitions in `.claude/agents/backend-reviewer.md`").

## Cross-references

- **Migration pack — companion scripts (2026-05):** Document in `AGENTS.md` / setup notes that migration users install the **full** script bundle from Refract's `scripts/` into `~/.claude/scripts/`, not only `validate-migration-artifacts.sh`. Canonical list: `templates/tool-adapters/_migration-pack-coverage.md` § **Companion scripts (2026-05)**.
- **Optimize pack — companion scripts (2026-05):** Document **`validate-optimize-artifacts.sh`** + **`optimize-parallel.sh`** for `/optimize`; see `templates/tool-adapters/_optimize-pack-coverage.md`.
- **Refactor pack — companion scripts (2026-05):** Document **`validate-refactor-artifacts.sh`** for `/refactor`; see `templates/tool-adapters/_refactor-pack-coverage.md`.
- **Polish pack — companion scripts (2026-05):** Document **`validate-polish-artifacts.sh`** + **`polish-parallel.sh`** for `/polish` (stack-conditional — frontend / backend / data / mobile evidence); frontend rows additionally gated by **`check_frontend_verb_vocabulary`** against the closed 19-verb **`ui-design-sweep`** set (ui-ux pack v1.1+); see `templates/tool-adapters/_polish-pack-coverage.md` + `templates/tool-adapters/_ui-ux-pack-coverage.md`.
- **Align pack — companion scripts (2026-05):** Document **`validate-align-artifacts.sh`** + **`align-parallel.sh`** for `/align`; see `templates/tool-adapters/_align-pack-coverage.md`.
- **Audit pack — companion scripts (2026-05):** `/audit` artifacts live under `ai/audit/**` (`plan.md`, `progress.md`, per-axis subfiles `_arch.md` / `_quality.md` / `_security.md` / `_db.md` / `_perf.md` / `_scale.md` / `_infra.md` / `_observability.md`, `final-report.md`, `assessment.md`). **Three output modes**: default (execute), `--plan-only` (ranked fix-plan in `plan.md` — executor handoff), `--assess` (8-section senior-engineer narrative in `assessment.md` — what's good / improve / unify / extract / simplify / redesign / remove / optimize — reader handoff). Validator **`validate-audit-artifacts.sh`** ships in `scripts/` — halts on hand-waves (`etc.`, `would be slow`, `at scale this is bad`) and requires P0 findings to cite a target-RPS failure mode (`check_no_handwaves_audit_plan` + `check_p0_failure_mode_cited`; `--strict` adds `<file:line>` citation enforcement on P0/P1/P2). Dispatches existing pack scripts internally (`validate-optimize-artifacts.sh`, `validate-align-artifacts.sh`, `validate-polish-artifacts.sh`) for the architecture / SOLID / clean-code / API-consistency axes; security + DB + scale axes use their respective pack agents and skills directly. See `commands/audit.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **Unify-surfaces pack — companion scripts (2026-05):** `/unify-surfaces` (frontend-only, sibling to `/polish`) artifacts live under `ai/unify-surfaces/**` (`progress.md`, per-category inventory, canonical-wrapper decision evidence, `final-report.md`). Validator **`validate-unify-surfaces-artifacts.sh`** is **planned** — will check per-category inventory completeness, canonical-wrapper decision citations, idioms-update co-commit (`_extracted-idioms.md § Wrappers` updated in same commit), `Reuse-Before-Create` enforcement (extracting a duplicate where a shared wrapper exists fails). 7 default categories: tables / forms / headers / tabs / filters / buttons / validation. Validation is a 3-part pipeline (composable + components + API-error mapper), not a single wrapper. Halts on `PROJECT_KIND` not in `frontend-* / mobile-web / mobile-rn` with redirect to `/polish`. See `commands/unify-surfaces.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **`/upgrade-dep` (dependency / framework / runtime upgrade, any ecosystem, 2026-09):** one bounded version span under ONE app — not a V1→V2 port (`/migrate`) and not a staleness report (`/dependency-vuln-check`). A translation MUST preserve four things or it is not this command: (1) **cite-or-halt on the vendor's breaking-change source** for the exact span — a major upgraded from recollection is the defect the halt exists for; (2) the **parity oracle is pinned and its baseline captured BEFORE the first edit**, chosen by `PROJECT_KIND` (suite + boot + route inventory + contract diff for `backend-*`; typecheck + build + route-mount sweep for `frontend-*` / `mobile-web`; **both** platform targets building for `mobile-rn` / `mobile-native` (Flutter and the native toolchains alike); exported-symbol diff for a library) — a project with no oracle gets the cheapest one committed first, never a silent pass; (3) **staged commits, never mixed** — manifest+lock, then the codemod's output verbatim and alone, then one commit per breaking-change item, then config re-shaping, so `git revert <codemod-sha>` stays a real rollback; (4) **majors one at a time** and, for a runtime-class upgrade, every in-repo pin (version file, manifest constraint, Dockerfile `FROM`, CI matrix, deploy runtime) moves in the same run or the run halts — a pin outside the repo is named under `Risks:`, never dropped. No ledger, no `progress.md`: it is one-shot. The run closes with the mandatory `Not validated:` / `Risks:` / `Revert:` block plus paste-ready next steps; **no `validate-*-artifacts.sh` ships for it** — the contract is carried by the command's own halt conditions, so an adapter must not claim a script gate it does not have. Surface it through the same native path this adapter already uses for `/migrate`. The run is shell-heavy (package manager, codemod, oracle); where this tool gates shell execution, document that seam rather than reporting an upgrade that never ran. See `commands/upgrade-dep.md` + `templates/tool-adapters/_orchestration-sync.md`.
- **Orchestration / validator sync:** **`templates/tool-adapters/_orchestration-sync.md`** — discipline paths (`ai/migrate/progress.md`), optimize oracle fallbacks, align 21-verb closure vocabulary, polish validator env (`QUIET=1`; no `--strict` CLI), refactor hook paths.
- **`/task` integration (MCP-backed):** provider-agnostic task executor — Trello / Jira / Linear / GitHub Issue → fetch → normalize → dispatch → write-back (in-progress → comment → review/done). This tool surfaces it as `.agents/skills/task/SKILL.md` (Open Agent Skills); needs a task-provider MCP from `scripts/detect-mcp.sh` (gated on the repo's own `.env` creds). It routes to Codex specialist skills in place of `/do`. Canonical recipe + per-tool matrix: `templates/tool-adapters/_task-integration-coverage.md`; lifecycle: `commands/task.md`; providers: `templates/integrations/task-providers.md`.
- **`/delegate` (cross-tool dispatch, CLI-backed):** hand ONE bounded task to a **different** AI coding CLI running as a separate process against this tree, then review the diff and commit it yourself — the relay never commits. This tool surfaces it as `.agents/skills/delegate/SKILL.md` (Open Agent Skills — Codex has no user-extensible slash surface, so it is invoked via `/skills` or `$delegate`). Hosting is **partial**, and honestly so: Codex has a Bash tool and can launch the relay, but this adapter also records "no headless mode for fully autonomous loops — the user must press through approval prompts", which turns the 30-minute watchdog into a human-attended wait. **That line contradicts the bullet directly above it** (parallel workers spawned per row via `codex exec`) and `_registry.md`'s verified `codex exec`; until one of them is corrected, treat hosting as partial rather than pick a side. As an **implementer** it is `codex` (read-only `--sandbox read-only`, resume `codex exec resume <id>`). Canonical recipe + per-tool matrix: `templates/tool-adapters/_delegate-integration-coverage.md`; contract: `commands/delegate.md`; relay: `scripts/delegate-relay.sh`.
- **Project-memory recall (`/recall` + `recall-inject.sh`):** BM25 retrieval over this project's existing `ai/` memory — the `ai/dynamic/` sinks, the don't-retry catalog at `ai/failures/_index.md`, promoted ADRs / patterns / conventions, and the archives. Adds no sink and stores nothing; every row is a **POINTER** (`path:line`), never a paraphrase. Two halves that rank tools differently: the `/recall` command a human invokes, and the opt-in (`touch .claude/.recall`) prompt-time hook that surfaces the same memory unasked. **The cheapest port in the set — the script runs unmodified.** Codex's `UserPromptSubmit` event name *and* its `hookSpecificOutput.additionalContext` output envelope match Claude Code exactly, so `.codex/hooks.json` needs no payload shim; recall is the **second tenant** on the event this adapter already uses for `inject-path-rules.sh`, not a new mechanism. Query half is `.agents/skills/recall/SKILL.md` — reached via `/skills` or `$recall`, not a slash command. Canonical recipe + per-tool matrix: `templates/tool-adapters/_memory-recall-coverage.md`; command: `templates/packs/learning/commands/recall.md`; hook: `templates/repo-baseline/.claude/hooks/recall-inject.sh`; engine: `scripts/pack-search.py --catalog=memory` + `scripts/gen-memory-catalog.py` (**install the pair into `~/.claude/scripts/` — same directory, or the hook silently no-ops**).
- **Actionable next steps — universal report contract (2026-05):** Every report-producing command (`/optimize`, `/polish`, `/align`, `/migrate`, `/refactor`, `/audit`, `/unify-surfaces`) MUST end its `final-report.md` with a `## Actionable next steps` section per **`templates/snippets/actionable-next-steps.md`** — paste-ready commands. Validator gate: **`check_actionable_next_steps`** halts when missing or prose-not-args. Document in `AGENTS.md` for AGENTS.md-consuming tools.
- Every other adapter references this one — it writes the shared file.
- `claude-code/adapter.md` — source of rule content.
- `gemini/adapter.md` — GEMINI.md is parallel to AGENTS.md for Gemini CLI.
- `ai/references/tool-parity.md` — gap matrix.
