# Tool adapters

One folder per AI coding tool. Each `<tool>/adapter.md` says which files that tool reads, their format, and how to turn this framework's rules, commands, agents, skills and hooks into them. `/setup-project-adapters` follows it.

`.claude/` is the source. `scripts/apply-adapter-sync.sh` writes every copy a script can write; the page covers what a person or model must write.

| Tool | Folder | Main files |
|---|---|---|
| Claude Code | `claude-code/` | `.claude/`, `CLAUDE.md` |
| OpenCode | `opencode/` | `opencode.json`, `.opencode/` |
| Cursor | `cursor/` | `.cursor/` |
| Aider | `aider/` | `.aider.conf.yml`, `CONVENTIONS.md` |
| Continue.dev | `continue/` | `.continue/` |
| Cline / Roo | `cline/` | `.clinerules/`, `.cline/skills/` |
| Windsurf (now Devin) | `windsurf/` | `.windsurf/rules/`, `.agents/skills/`, `.devin/agents/` |
| GitHub Copilot | `copilot/` | `.github/copilot-instructions.md`, `.github/` |
| Codex (OpenAI) | `codex/` | `AGENTS.md`, `.agents/skills/`, `.codex/` |
| Gemini CLI | `gemini/` | `GEMINI.md`, `.gemini/`, `.agents/skills/` |
| Kimi Code (Moonshot) | `kimi/` | `.agents/skills/`, `.kimi-code/agents/` |
| Qwen Code (Alibaba) | `qwen/` | `QWEN.md`, `.qwen/` |

`AGENTS.md` is written in every project, by the `codex` page. All these files can sit in one repo together. Each tool works from its own files, without `.claude/` present: the standalone-tool guarantee.

## Finding the tools a project uses

When `--tools` is not given:

| Found in the repo | Tool |
|---|---|
| `.claude/` | Claude Code |
| `opencode.json` | OpenCode |
| `.codex/`, `AGENTS.override.md`, `<!-- managed-by: codex -->` in `AGENTS.md`, or `.agents/skills/` with no other tool that reads it (Kimi, Windsurf, Gemini) | Codex |
| `AGENTS.md` alone | nothing: every tool reads it |
| `.cursor/` or `.cursorrules` | Cursor |
| `.aider.conf.yml` or `.aiderignore` | Aider |
| `.continue/` | Continue.dev |
| `.clinerules` (file or folder) | Cline |
| `.windsurf/`, `.devin/` or `.windsurfrules` | Windsurf |
| `.github/copilot-instructions.md` | Copilot |
| `GEMINI.md` | Gemini CLI |
| `.kimi-code/`, or `.kimi/` of the archived one | Kimi Code |
| `.qwen/` or `QWEN.md` | Qwen Code |
| nothing | Claude Code and `AGENTS.md` |

A tool with no folder here: say "Detected X, no adapter available" and go on.

## Shared pages

| Page | Open it when |
|---|---|
| [`_registry.md`](_registry.md) | you choose what to write for a tool, or add a tool |
| [`_discipline-enforcement.md`](_discipline-enforcement.md) | you write `AGENTS.md`: the rules block |
| [`_hooks.md`](_hooks.md) | you write a tool's hooks |
| [`_orchestration-sync.md`](_orchestration-sync.md) | you copy a top-level command; it links the page of each pack |
| [`_task-integration-coverage.md`](_task-integration-coverage.md) | you copy `/task` |
| [`_delegate-integration-coverage.md`](_delegate-integration-coverage.md) | you copy `/delegate` |
| [`_memory-recall-coverage.md`](_memory-recall-coverage.md) | you copy `/recall` or its hook |
| [`_template-author-scripts.md`](_template-author-scripts.md) | you edit Refract's own templates |
