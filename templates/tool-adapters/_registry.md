# The 12 tools, and what each can do

`/setup-project` reads this page to choose what to write for each tool. How a tool's files look is on its own page, `<key>/adapter.md`.

**R** rules · **A** agents · **S** skills · **C** commands · **H** hooks that can block · **N** rules by path. ✓ native · ~ partly, or written as another kind of file · no.

| Tool | Key | R | A | S | C | H | N | Files written |
|---|---|---|---|---|---|---|---|---|
| Claude Code | `claude-code` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `.claude/`, `CLAUDE.md` |
| OpenCode | `opencode` | ✓ | ✓ | ✓ | ✓ | ~ | ~ | `opencode.json`, `.opencode/{agents,commands,skills,plugins}/` |
| Cursor | `cursor` | ✓ | ~ | ✓ | ✓ | ✓ | ✓ | `.cursor/{rules,skills,commands}/`, `.cursor/hooks.json` |
| Aider | `aider` | ✓ | no | no | no | ~ | no | `.aider.conf.yml`, `CONVENTIONS.md`, `.aiderignore` |
| Continue.dev | `continue` | ✓ | ~ | ~ | ✓ | no | ✓ | `.continue/config.yaml`, `.continue/{rules,prompts}/` |
| Cline / Roo | `cline` | ✓ | ~ | ✓ | ✓ | ✓ | ✓ | `.cline/{skills,hooks}/`, `.clinerules/`, `.clinerules/{hooks,workflows}/` |
| Windsurf (now Devin Desktop) | `windsurf` | ✓ | ~ | ✓ | ~ | ✓ | ✓ | `.windsurf/rules/`, `.agents/skills/`, `.devin/agents/`, `.devin/hooks.v1.json` |
| GitHub Copilot | `copilot` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `.github/copilot-instructions.md`, `.github/{instructions,prompts,agents,skills,hooks}/` |
| Codex (OpenAI) | `codex` | ✓ | ~ | ✓ | ~ | ✓ | ~ | `AGENTS.md`, `.agents/skills/`, `.codex/hooks.json` |
| Gemini CLI | `gemini` | ✓ | ✓ | ✓ | ✓ | ✓ | no | `GEMINI.md`, `.gemini/{commands,agents}/`, `.agents/skills/`, `.gemini/settings.json` |
| Kimi Code (Moonshot) | `kimi` | ✓ | ✓ | ✓ | ~ | ✓ | no | `.agents/skills/`, `.kimi-code/agents/`; hooks go in the person's own `~/.kimi-code/config.toml` |
| Qwen Code (Alibaba) | `qwen` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `QWEN.md`, `.qwen/settings.json`, `.qwen/{commands,agents,skills}/`, `.qwen/rules/` |

**H is about blocking only.** A tool can block and still throw away the text a hook prints. Whether text added at prompt time reaches the model: [`_memory-recall-coverage.md`](_memory-recall-coverage.md).

## Command translation: does the copy do the work?

A command copied into the wrong kind of file is read out and explained, not run. Use this kind of file, with this field:

| Tool | A command becomes | Without this it does not run |
|---|---|---|
| Claude Code | `.claude/commands/<name>.md` | nothing to add |
| OpenCode | `.opencode/commands/<name>.md` | `agent: build` (`plan` for a read-only command) |
| Cursor | `.cursor/skills/<name>/SKILL.md` | `name`, `description` |
| Continue | `.continue/prompts/<name>.md` | `invokable: true`, and the person in Agent mode |
| Copilot | `.github/prompts/<name>.prompt.md` | VS Code's old Local agent; anywhere else the person asks for it in words |
| Cline | `.cline/skills/<name>/SKILL.md` | `name` (the folder's), `description` |
| Windsurf | `.agents/skills/<name>/SKILL.md` | `name`, `description` |
| Codex | `.agents/skills/<name>/SKILL.md` | `name`, `description`, and an EXECUTE NOW opening |
| Gemini | `.gemini/commands/<name>.toml` | TOML, with `description` and `prompt` |
| Kimi | `.agents/skills/<name>/SKILL.md` | `name`, `description`, and an EXECUTE NOW opening |
| Qwen | `.qwen/commands/<name>.md` | nothing to add |
| Aider | a section of `CONVENTIONS.md` | EXECUTE NOW; the person asks for it in words |

## Standalone-tool guarantee

Every tool must work from its own files, **without `.claude/` present**. Use the tool's own folder for each kind of file; never push commands or agents into its rules folder. Where the tool has no such kind, write the nearest form and name the gap under "Driver-dependent safety".

Always written, whichever tools are chosen:

- `AGENTS.md`, by the `codex` page. The other tools point at it.
- `CLAUDE.md`, by the `claude-code` page. When Claude Code is not chosen, `.claude/` is not written.
- `ai/`, the project's knowledge. Every main file points at it.

## Which tools

1. `--tools claude-code,cursor`: that list.
2. `--tools auto`, or nothing: look for the signs in [`README.md`](README.md).
3. No sign: `claude-code` and `AGENTS.md`.

A new tool's folder found on a later run: ask once, then run its page.

## Top-level orchestration commands

Commands and packs are copied by one general contract: every command, every agent, every skill, every rule (`commands/setup-project-adapters.md`). These need more:

| Commands | What a copy needs |
|---|---|
| `/setup-project`, `/setup-project-adapters`, `/setup-project-health`, `/scaffold-project`, `/refine-prompt` | nothing. They may stay in Claude Code only |
| `/roadmap`, `/align`, `/optimize`, `/refactor`, `/polish`, `/audit`, `/unify-surfaces`, `/upgrade-dep` | they send work to several agents. Elsewhere the steps run in order, or through `scripts/<command>-parallel.sh`: [`_orchestration-sync.md`](_orchestration-sync.md) |
| `/task` | a way to reach the board: [`_task-integration-coverage.md`](_task-integration-coverage.md) |
| `/delegate` | a shell and a second CLI: [`_delegate-integration-coverage.md`](_delegate-integration-coverage.md) |
| `/recall` and its hook | a shell for one half, a prompt hook for the other: [`_memory-recall-coverage.md`](_memory-recall-coverage.md) |
| `/do` | Claude Code only. Elsewhere the person names the command |

`/analyze-task` and `/expand-task` write `specs/<file>` with a `Spec-ID`; `/add-feature` takes that path. The file is the handover, so it works between any two tools.

## When a new pack is added: no adapter work

The general contract already copies it. Write a `_<name>-pack-coverage.md` only when the pack brings one of these:

1. a top-level command that sends work to several agents;
2. a script the person must install;
3. a hook, or a folder a hook must watch;
4. a file another tool must read or write in an exact shape.

A regulatory overlay is text inside `ai/`, so it needs nothing.

## Each `<tool>/adapter.md`

Four headings are required: **Target files**, **File formats**, **Idempotency**, **Full artifact translation**. A **Hooks** heading names every hook in `.claude/settings.json`, wired or not ([`_hooks.md`](_hooks.md)). At most 1,500 words.

A new tool: its folder with `adapter.md` and `_version.json`, a row in both tables above, a row in [`README.md`](README.md), one in `commands/setup-project-adapters.md` and a column in `templates/repo-baseline/ai/references/tool-parity.md`. `scripts/lint-tool-parity.sh` checks them. A tool that has a kind of file which runs must not get its commands as plain text.

## Maintaining pack templates

What to run after editing `templates/packs/` or `commands/` in Refract: [`_template-author-scripts.md`](_template-author-scripts.md).
