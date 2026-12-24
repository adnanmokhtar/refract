# `/task` in each tool

`/task` takes one card from the board, does it, and writes the status back. Open this page when you copy it to another tool. The command is `commands/task.md`; the boards are in `templates/integrations/task-providers.md`.

## What changes outside Claude Code

The card is built on the `/task` page itself, so a copy works alone. Only the full path (`--path=full`) hands the code to a routed command: there the copy names this tool's own copy of it (`add-feature`, `fix-bug`, `enhance-ui` and so on). `/do` exists only in Claude Code.

Claude Code also has a guard, `card-record-gate`, that stops a pull request whose card record does not hold. It cannot be copied. Before the pull request, run `python3 .claude/scripts/card-file.py check <file> --base=<branchFrom>` by hand; on the full path, `requirements-check.py <record folder>` as `templates/snippets/task-full.md` says.

| Tool | The copy | How it reaches the board |
|---|---|---|
| Claude Code | `.claude/commands/task.md` | `.mcp.json`, written by `detect-mcp.sh --apply` |
| Cursor | `.cursor/skills/task/SKILL.md` | `.cursor/mcp.json`, written by the same script |
| Copilot | `.github/prompts/task.prompt.md`, `mode: agent` | `.vscode/mcp.json`, written by the same script. Its main key is `servers`; a file with `mcpServers` is ignored without an error |
| OpenCode | `.opencode/commands/task.md`, `agent: build` | the tool's own config, by hand |
| Codex | `.agents/skills/task/SKILL.md` | the tool's own config, by hand |
| Gemini | `.gemini/commands/task.toml` | the tool's own config, by hand |
| Qwen | `.qwen/commands/task.md` | the tool's own config, by hand |
| Kimi | `.kimi/skills/task/SKILL.md` | the tool's own config, by hand |
| Continue | `.continue/prompts/task.md`, `invokable: true`, Agent mode | the tool's own config, by hand |
| Windsurf | `.windsurf/workflows/task.md` | `~/.codeium/windsurf/mcp_config.json`, once per computer |
| Cline | `.cline/skills/task/SKILL.md` | `cline_mcp_settings.json` in VS Code's storage, once per computer |
| Aider | a section of `CONVENTIONS.md`, EXECUTE NOW | no MCP: `curl` with the keys in `.env` |

By hand: the block to paste is in `.claude/_mcp-recommendations.md`.

## What every copy keeps

- **No MCP, or it answers 401: use the board's REST API with the keys in `.env`**, for reading and for writing back. Stop only when there is no MCP and no key: "Provider not configured", with the names of the keys to add. ClickUp always goes by REST.
- The flags `--prompt-only` (print the prompt, do nothing), `--to=<command>`, `--no-writeback` and `--review-only` (never move to Done).
- Every stop that waits for the person.
- The report marks each `Done when` line met or not met, as it is. An unmet line is never reported as met.
- A failed write to the board does not lose the work: say it failed and print the command that posts it by hand.

## Adding one

- **A board:** a block in `templates/integrations/task-providers.md` and an entry in `scripts/detect-mcp.sh`. Nothing here changes.
- **A tool:** a row above.
