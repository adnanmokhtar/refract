# The 12 tools, and what each can do

What to write for each tool. How its files look: `<key>/adapter.md`.

**R** rules · **A** agents · **S** skills · **C** commands · **H** hooks that can block · **N** rules by path. ✓ native · ~ partly, or as another kind of file · no.

| Tool | Key | R | A | S | C | H | N | Files written |
|---|---|---|---|---|---|---|---|---|
| Claude Code | `claude-code` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `.claude/`, `CLAUDE.md` |
| OpenCode | `opencode` | ✓ | ✓ | ✓ | ✓ | ~ | ~ | `opencode.json`, `.opencode/{agents,commands,skills,plugins}/` |
| Cursor | `cursor` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `.cursor/{rules,skills,agents,commands}/`, `.cursor/hooks.json` |
| Aider | `aider` | ✓ | no | no | no | ~ | no | `.aider.conf.yml`, `CONVENTIONS.md`, `.aiderignore` |
| Continue.dev | `continue` | ✓ | ~ | ~ | ✓ | no | ✓ | `.continue/config.yaml`, `.continue/{rules,prompts}/` |
| Cline / Roo | `cline` | ✓ | ~ | ✓ | ✓ | ✓ | ✓ | `.cline/{skills,hooks}/`, `.clinerules/`, `.clinerules/{hooks,workflows}/` |
| Windsurf (now Devin Desktop) | `windsurf` | ✓ | ✓ | ✓ | ~ | ✓ | ✓ | `.windsurf/rules/`, `.agents/skills/`, `.devin/agents/`, `.devin/hooks.v1.json` |
| GitHub Copilot | `copilot` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `.github/copilot-instructions.md`, `.github/{instructions,agents,skills,hooks}/` |
| Codex (OpenAI) | `codex` | ✓ | ✓ | ✓ | ~ | ✓ | ~ | `AGENTS.md`, `.agents/skills/`, `.codex/agents/`, `.codex/hooks.json` |
| Gemini CLI | `gemini` | ✓ | ✓ | ✓ | ✓ | ✓ | no | `GEMINI.md`, `.gemini/{commands,agents}/`, `.agents/skills/`, `.gemini/settings.json` |
| Kimi Code (Moonshot) | `kimi` | ✓ | ✓ | ✓ | ~ | ✓ | no | `.agents/skills/`, `.kimi-code/agents/`; hooks go in the person's own `~/.kimi-code/config.toml` |
| Qwen Code (Alibaba) | `qwen` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `QWEN.md`, `.qwen/settings.json`, `.qwen/{commands,agents,skills}/`, `.qwen/rules/` |

**H is about blocking only.** Whether text a hook adds reaches the model: [`_memory-recall-coverage.md`](_memory-recall-coverage.md).

## Command translation: does the copy do the work?

A command in the wrong kind of file is read out and explained, not run.

| Tool | A command becomes | Without this it does not run |
|---|---|---|
| Claude Code | `.claude/commands/<name>.md` | nothing to add |
| OpenCode | `.opencode/commands/<name>.md` | `agent: build` (`plan` for a read-only command) |
| Cursor | `.cursor/skills/<name>/SKILL.md` | `name`, `description` |
| Continue | `.continue/prompts/<name>.md` | `invokable: true`, and the person in Agent mode |
| Copilot | `.github/skills/<name>/SKILL.md` | `name` (the folder's), `description` |
| Cline | `.cline/skills/<name>/SKILL.md` | `name` (the folder's), `description` |
| Windsurf | `.agents/skills/<name>/SKILL.md` | `name`, `description` |
| Codex | `.agents/skills/<name>/SKILL.md` | `name`, `description`, and an EXECUTE NOW opening |
| Gemini | `.gemini/commands/<name>.toml` | TOML, with `description` and `prompt` |
| Kimi | `.agents/skills/<name>/SKILL.md` | `name`, `description`, and an EXECUTE NOW opening |
| Qwen | `.qwen/commands/<name>.md` | nothing to add |
| Aider | a section of `CONVENTIONS.md` | EXECUTE NOW; the person asks for it in words |

## Standalone-tool guarantee

Every tool works from its own files, **without `.claude/` present**. Each kind of artifact goes in the tool's own folder for it; commands and agents never go in its rules folder. No such kind: the nearest form, and the gap named under "Driver-dependent safety".

Always written: `AGENTS.md` (by the `codex` page; the others point at it), `CLAUDE.md` (by the `claude-code` page; without Claude Code chosen, `.claude/` is not written), and `ai/`.

## Which tools

`--tools <list>`: that list. `auto` or nothing: the signs in [`README.md`](README.md); no sign: `claude-code` and `AGENTS.md`. A new tool's folder found on a later run: ask once, then run its page.

## Top-level orchestration commands

Every command, agent, skill and rule is copied by one contract (`commands/setup-project-adapters.md`). These need more:

| Commands | What a copy needs |
|---|---|
| `/setup-project`, `/setup-project-adapters`, `/setup-project-health`, `/scaffold-project`, `/refine-prompt` | nothing; they may stay in Claude Code only |
| `/roadmap`, `/align`, `/optimize`, `/refactor`, `/polish`, `/audit`, `/unify-surfaces`, `/upgrade-dep` | they send work to several agents: elsewhere in order, or by `scripts/<command>-parallel.sh`: [`_orchestration-sync.md`](_orchestration-sync.md) |
| `/task` | a way to reach the board: [`_task-integration-coverage.md`](_task-integration-coverage.md) |
| `/delegate` | a shell and a second CLI: [`_delegate-integration-coverage.md`](_delegate-integration-coverage.md) |
| `/recall` and its hook | a shell for one half, a prompt hook for the other: [`_memory-recall-coverage.md`](_memory-recall-coverage.md) |
| `/do` | Claude Code only; elsewhere the person names the command |

`/analyze-task` and `/expand-task` write `specs/<file>` with a `Spec-ID`, and `/add-feature` takes that path: a handover that works between any two tools.

## When a new pack is added: no adapter work

Write a `_<name>-pack-coverage.md` only for a pack that brings a top-level command sending work to several agents, a script the person must install, a hook or a folder a hook watches, or a file another tool must read or write in an exact shape.

## Each `<tool>/adapter.md`

Required headings: **Target files**, **File formats**, **Idempotency**, **Full artifact translation**. **Hooks** names every hook in `.claude/settings.json`, wired or not ([`_hooks.md`](_hooks.md)). At most 1,500 words.

A new tool: its folder with `adapter.md` and `_version.json`, a row in both tables above and in [`README.md`](README.md), one in `commands/setup-project-adapters.md`, a column in `templates/repo-baseline/ai/references/tool-parity.md`. `scripts/lint-tool-parity.sh` checks them. A tool that has a kind of file which runs never gets its commands as plain text.
