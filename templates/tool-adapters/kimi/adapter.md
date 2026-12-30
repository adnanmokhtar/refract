# Kimi Code

**This is Kimi Code CLI (`~/.kimi-code/`). The older Python Kimi CLI (`~/.kimi/`) is archived and will stop working**; `kimi migrate` moves a person's settings.

Docs read: 2026-12-28 · https://www.kimi.com/code/docs/en/kimi-code-cli/customization/agents.html · https://raw.githubusercontent.com/MoonshotAI/kimi-code/main/docs/en/ + `customization/{agents,skills,hooks,plugins}.md`, `reference/{kimi-command,slash-commands,tools}.md`, `guides/migration.md`, `configuration/data-locations.md` · https://github.com/MoonshotAI/kimi-cli (README)

Tried 2026-12-29 on 2.9.1: `AGENTS.md`, the skills and the agent load, a guard stops a command and the model gets its reason.

A command becomes a skill: only a plugin can add a real slash command. No rules by path. It reads `AGENTS.md`.

## Target files

| File | Who writes it |
|---|---|
| `.agents/skills/<name>/SKILL.md`, commands and skills; `.kimi-code/agents/<name>.md`, one per agent | `apply-adapter-sync.sh` |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

A `.kimi/` folder is the archived tool's: the script names it and leaves it.

`~/.kimi-code/config.toml` is the person's. Never write it: show them the hooks to paste.

## File formats

**A skill**: `name` and `description`, both required. `whenToUse` helps the model choose; `disable-model-invocation: true` leaves it to the person. The body can use `$ARGUMENTS`; without it, what the person typed is added at the end.

Without the EXECUTE NOW lines the script puts at the top of a command's skill, Kimi reads the text as help.

**An agent**: Claude Code's format loads; the body is its system prompt.

```yaml
---
name: <name>
description: <what it does, when to use it>
tools: [Read, Grep, Glob]
---
```

- Tool names are Claude Code's and **case-sensitive**: `Read`, `Grep`, `Glob`, `Bash`, `Edit`, `Write`. A name Kimi lacks (`MultiEdit`) matches nothing. **Without `tools` it gets every tool**; `disallowedTools` takes some away.
- `model` is ignored.
- The script ends the body with: your last message is the complete result for the caller.

## Full artifact translation

- **Commands**: `/skill:<name>`, or `/<name>` when nothing else has that name. A skill with the same name keeps the file.
- **Agents**: Kimi finds them by itself. A judge has no `Bash`. It can start only `coder`, `explore` and `plan` unless `subagents:` names more, so a command that starts our agents runs in the main session.
- **Rules**: those in `AGENTS.md`; the rest is in `.claude/rules/`. Where the repo will lose `.claude/`, make each remaining rule a skill.
- **Side by side**: `kimi -p "<prompt>"`, one per row.
- **`/task`, `/delegate`, `/recall`, the big sweeps**: [`_orchestration-sync.md`](../_orchestration-sync.md).

## Hooks

`[[hooks]]` in the person's `~/.kimi-code/config.toml`; there is no project file. What each must keep: [`_hooks.md`](../_hooks.md).

| Kimi event (matcher) | Hooks |
|---|---|
| `PreToolUse` (`Bash`) | `guard-destructive`, `guard-irreversible`, `test-lane`, `test-lock` |
| `PreToolUse` (`Edit\|Write`) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership` (main session only: `agent_id` is `main`) |
| `PostToolUse` (`Edit\|Write`) | `post-edit-check`, `format-on-save`, `auto-test`, `inject-path-rules`, `inject-blast-radius` |
| `SessionStart` | `session-start` |
| `SubagentStop` | `persist-verdict`, `persist-review`, if a real payload holds the final message |
| `PreCompact` | `precompact-handoff` |
| `Stop` | `verify-gate`; it blocks once, the next stop goes through |
| by hand | `readers-gate` |
| `Notification` | `notify` |
| `SessionEnd` | `update-session-log` |
| not copied | `record-edit`, `agent-clock`, `card-record-gate`, `questions-gate`, `judge-bash-guard`: the payload has the agent's id, not its name. Keep `Bash` out of a judge's `tools` |

- To block (`PreToolUse`, `Stop`, `UserPromptSubmit`): exit 2, reason on stderr. There is no "ask".
- To add text: exit 0 with JSON, `hookSpecificOutput`: `additionalContext` at `SessionStart`, `UserPromptSubmit`, `PostToolBatch`; `appendToolOutput` at `PostToolUse`. **`PreToolUse` cannot add text.**
- **A hook that fails or runs out of time lets the action through.** Time is in seconds, 30 if not given.
- An entry has only `event`, `matcher`, `command`, `timeout`: any other field stops the config from loading.
- These hooks run in **every** project the person opens. Each must do nothing when its script is not there.

```toml
[[hooks]]
event = "PreToolUse"
matcher = "Edit|Write"
command = "[ ! -x .kimi-code/hooks/pre-edit-guard.sh ] || .kimi-code/hooks/pre-edit-guard.sh"
timeout = 10
```

Until the person pastes them, nothing is guarded: say so in the report and in § Driver-dependent safety.

## Idempotency

A skill's own project text stays between its `project-specific` markers. The setup owns the agent files it wrote; others stay.
