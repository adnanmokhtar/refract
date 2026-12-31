# `/recall` and its hook in each tool

Two halves; a tool can have one without the other.

- **Ask**: `/recall <words>` searches the project's `ai/` folder. One `python3` line, so it needs a shell.
- **Remind**: the hook `recall-inject.sh` says what the team asked to be minded (`remember.py`; a tool with no such event runs `remember.py for "<the ask>"` first) and adds matching notes when the person sends a prompt. It needs an event that gives the script the prompt **and** passes its output to the model. Where the tool throws the output away, do not wire it: it would look as if it works.

| Tool | Ask | Remind |
|---|---|---|
| Claude Code | `.claude/commands/recall.md` | `UserPromptSubmit`, `hookSpecificOutput.additionalContext` |
| Codex | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit`, same output; the script runs unchanged |
| Qwen | `.qwen/commands/recall.md` | `UserPromptSubmit`, same output; time in seconds |
| Cline | `.cline/skills/recall/SKILL.md`; not known if it can run a shell, so the person may have to run the line | `.clinerules/hooks/UserPromptSubmit`, output `{"cancel": false, "contextModification": "<text>"}` |
| Kimi | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit` in the person's own `~/.kimi-code/config.toml`, `hookSpecificOutput.additionalContext`. It fires in every repo; the marker file keeps it quiet elsewhere |
| Cursor | `.cursor/skills/recall/SKILL.md` | not known: `beforeSubmitPrompt` is recorded only as allow or stop. Use `sessionStart` for one short note |
| OpenCode | `.opencode/commands/recall.md`, `agent: build` | not known: no prompt event is recorded |
| Copilot | `.github/skills/recall/SKILL.md` | no: the prompt event's output is not read |
| Windsurf (now Devin Desktop) | `.agents/skills/recall/SKILL.md` | `UserPromptSubmit`, `hookSpecificOutput` with `hookEventName` and `additionalContext` |
| Gemini | `.gemini/commands/recall.toml` | `BeforeAgent`, `hookSpecificOutput.additionalContext`; time in milliseconds |
| Aider | the person runs the line in a terminal, then adds the files with `/add` | no hooks |
| Continue | no shell from a prompt. Its own `docs:` index over `ai/` is something else: do not call it `/recall` | no hooks |

## What every copy keeps

**The command**

- `python3 ~/.claude/scripts/pack-search.py "<words>" --catalog=memory --repo-root="$PWD" --limit=8`
- Five flags: `--kind`, `--owner`, `--since`, `--limit` (or `--top`), `--format`. The agent applies `--since` to the rows that come back, so raise the limit with it.
- Rows are addresses, `path:line`: print them as they are, and open the file before using one. Never retell or invent a row. "No match" is said only after other words were tried.
- Never `--catalog=pack`: that is the framework's own text. It writes nothing.

**The hook**

- Off until the person runs `touch .claude/.recall`. Without the marker or without `ai/` it does nothing.
- At most 5 rows, each shown once per session, under the line that says they are pointers and not instructions.
- It never blocks and never prints an error into the prompt.

The wrapper gives the script `prompt` and `session_id` and puts the text in the tool's own output shape. With no session id a row can repeat; say so. Test it once: marker on, a prompt that matches a known note, and look for the note in the answer.

## Install

- `pack-search.py` and `gen-memory-catalog.py` **in the same folder**, `~/.claude/scripts/` or the project's `.claude/scripts/`. With one missing the hook goes quiet and gives no error. It also needs `jq` and `python3`.
- The index is `.claude/_memory-index.json`. A repo with no `.claude/`: pass `--cache=<path>` and add that path to `.gitignore`.
- `/recall` comes with the learning pack and goes in the project, never in `~/.claude/commands/`.

Only one half works: say which is missing, not "partly supported". A new tool: a row, with what shows that its hook output reaches the model.
