# `/recall` and its hook in each tool

Two halves, and a tool can have one without the other. Open this page when you copy either.

- **Ask**: the command `/recall <words>` searches the project's `ai/` folder. It is one `python3` line, so it needs a shell.
- **Remind**: the hook `recall-inject.sh` runs when the person sends a prompt and adds matching notes. It needs an event that gives the script the prompt **and** passes the script's output to the model. If the tool throws the output away, do not wire it: it would look as if it works.

| Tool | Ask | Remind |
|---|---|---|
| Claude Code | `.claude/commands/recall.md` | `UserPromptSubmit`, `hookSpecificOutput.additionalContext` |
| Codex | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit`, same output; the script runs unchanged |
| Qwen | `.qwen/commands/recall.md` | `UserPromptSubmit`, same output; time in seconds |
| Cline | `.cline/skills/recall/SKILL.md`; not known if it can run a shell, so the person may have to run the line | `.clinerules/hooks/UserPromptSubmit`, output `{"cancel": false, "contextModification": "<text>"}` |
| Kimi | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit` in the person's own `~/.kimi-code/config.toml`, `hookSpecificOutput.additionalContext` |
| Cursor | `.cursor/skills/recall/SKILL.md` | not known: `beforeSubmitPrompt` is recorded only as allow or stop. Use `sessionStart` for one short note |
| OpenCode | `.opencode/commands/recall.md`, `agent: build` | not known: no prompt event is recorded |
| Copilot | `.github/prompts/recall.prompt.md`, `mode: agent` | no: the prompt event's output is not read |
| Windsurf (now Devin Desktop) | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit`, `hookSpecificOutput` with `hookEventName` and `additionalContext` |
| Gemini | `.gemini/commands/recall.toml` | `BeforeAgent`, `hookSpecificOutput.additionalContext`; time in milliseconds |
| Aider | the person runs the line in a terminal, then adds the files with `/add` | no hooks |
| Continue | no shell from a prompt. Its own `docs:` index over `ai/` is something else: do not call it `/recall` | no hooks |

Kimi's hook is set for the person, not the project, so it fires in every repo. Only the marker file below keeps it quiet elsewhere.

## What every copy keeps

**The command**

- The line: `python3 ~/.claude/scripts/pack-search.py "<words>" --catalog=memory --repo-root="$PWD" --limit=8`
- The five flags: `--kind`, `--owner`, `--since`, `--limit` (or `--top`), `--format`. `--since` is applied by the agent to the rows that come back, so raise the limit with it.
- Rows are addresses, `path:line`. Print them as they are and open the file before using one. Never retell a row, never invent one. No match is said as "no match", and other words are tried first.
- It searches this one project. Never `--catalog=pack`: that is the framework's own text.
- It writes nothing.

**The hook**

- Off until the person runs `touch .claude/.recall`. Without the marker or without `ai/` it does nothing.
- At most 5 rows, each shown once per session, under the line that says they are pointers and not instructions.
- It never blocks and never prints an error into the prompt.

The wrapper gives the script `prompt` and `session_id` (map the tool's own names) and puts the text in the tool's own output shape. With no session id a row can repeat; say so. Then test it once: marker on, a prompt that matches a known note, and look for the note in the answer.

## Install

- `pack-search.py` and `gen-memory-catalog.py` **in the same folder**, `~/.claude/scripts/` or the project's `.claude/scripts/`. With one missing the hook goes quiet and gives no error.
- The hook also needs `jq` and `python3`.
- The search keeps its index in `.claude/_memory-index.json`. A repo with no `.claude/`: pass `--cache=<path>` and add that path to `.gitignore`.
- `/recall` comes with the learning pack and goes in the project, never in `~/.claude/commands/`.

Only one half works: say which one is missing, not "partly supported". A new tool: add a row, with what shows that its hook output reaches the model.
