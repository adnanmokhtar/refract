# Tool adapters

One folder per AI coding tool. `<tool>/adapter.md` says which files the tool reads, their format, and how this framework's rules, commands, agents, skills and hooks become them. `/setup-project-adapters` follows it. `.claude/` is the source; `scripts/apply-adapter-sync.sh` writes every copy a script can write.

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

All can sit in one repo. Each works from its own files, without `.claude/` present: the standalone-tool guarantee.

## Finding the tools a project uses

When `--tools` is not given:

| Found in the repo | Tool |
|---|---|
| `.claude/` | Claude Code |
| `opencode.json` or `.opencode/` | OpenCode |
| `.codex/`, `AGENTS.override.md`, `<!-- managed-by: codex -->` in `AGENTS.md`, or `.agents/skills/` with no other tool that reads it (Kimi, Windsurf, Gemini) | Codex |
| `AGENTS.md` alone | nothing: every tool reads it |
| `.cursor/` or `.cursorrules` | Cursor |
| `.aider.conf.yml` or `.aiderignore` | Aider |
| `.continue/` | Continue.dev |
| `.clinerules` (file or folder) or `.cline/` | Cline |
| `.windsurf/`, `.devin/` or `.windsurfrules` | Windsurf |
| `.github/copilot-instructions.md` or `.github/agents/` | Copilot |
| `GEMINI.md` | Gemini CLI |
| `.kimi-code/`, or `.kimi/` of the archived one | Kimi Code |
| `.qwen/` or `QWEN.md` | Qwen Code |
| nothing | Claude Code and `AGENTS.md` |

A tool with no folder here: "Detected X, no adapter available", and go on.

## Shared pages

| Page | Open it when |
|---|---|
| [`_registry.md`](_registry.md) | you choose what to write for a tool, or add a tool |
| [`_discipline-enforcement.md`](_discipline-enforcement.md) | you write `AGENTS.md`: the rules block |
| [`_hooks.md`](_hooks.md) | you write a tool's hooks |
| [`_orchestration-sync.md`](_orchestration-sync.md) | you copy a top-level command or a pack; it links their pages |
| [`_template-author-scripts.md`](_template-author-scripts.md) | you edit Refract's own templates |
