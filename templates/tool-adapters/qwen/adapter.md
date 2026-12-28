# Qwen Code

Docs: https://qwenlm.github.io/qwen-code-docs/en/ · https://qwenlm.github.io/qwen-code-docs/en/users/features/hooks/

The closest to Claude Code: commands, agents, skills and hooks, each in its own folder. It has no rules by path; a hook fills that.

## Target files

| File | Who writes it |
|---|---|
| `.qwen/commands/<name>.md`, `.qwen/agents/<name>.md`, `.qwen/skills/<name>/SKILL.md` | `apply-adapter-sync.sh` |
| `QWEN.md` | you |
| `.qwen/settings.json` | you, the `hooks` key only |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

Never touch `~/.qwen/`.

## File formats

`QWEN.md` loads in every session. `AGENTS.md` is always written, so this file only points at it:

```markdown
<!-- managed-by: qwen-adapter -->
<!-- generated:start -->
# <Project>

Read `AGENTS.md` before any work: the project, its rules, where everything is.
Commands: type `/<name>`. They are in `.qwen/commands/`.
<!-- generated:end -->
```

- **A command**: `description`, then the text. `{{args}}` is what the person typed. A sub-folder becomes a prefix: `git/commit.md` is `/git:commit`.
- **An agent**: `name`, `description`, `model` (`inherit` if not given), `tools` from `read_file`, `read_many_files`, `write_file`, `run_shell_command`. Leave out `write_file` for a read-only one. The script copies Claude Code's `tools:` line as it is, so check that a read-only agent really cannot write.
- **A skill**: `name` and `description`, both filled.

`.toml` commands are the old form and still load. If one has the same name as a command you write, stop and ask the person which one to keep.

## Full artifact translation

- **Commands, agents, skills**: copied by the script, one for one. A subagent cannot start another one.
- **Rules**: those that matter every time are in `AGENTS.md`. Rules with `paths:` come in through the `inject-path-rules` hook.
- **Side by side**: `scripts/<command>-parallel.sh` starts one `qwen -p "<prompt>" --print` per row.

## Hooks

In `.qwen/settings.json`, key `hooks`. The event names are Claude Code's. Read [`_hooks.md`](../_hooks.md) for what each must keep.

| Qwen event | Hooks |
|---|---|
| `PreToolUse` (shell) | `guard-destructive`, `guard-irreversible` (`ask`), `test-lane`, `test-lock`, `judge-bash-guard` |
| `PreToolUse` (edit, write) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership`, `inject-path-rules`, `inject-blast-radius` |
| `PostToolUse` | `post-edit-check`, `format-on-save`, `auto-test` |
| `SessionStart` | `session-start` |
| `SubagentStop` | `persist-verdict`, `persist-review` |
| `PreCompact` | `precompact-handoff` |
| `Stop` | `verify-gate` |
| by hand | `readers-gate`: `python3 .claude/scripts/card-file.py team --base=<base>` before the report names who reads the change |
| `Notification` | `notify` |
| `SessionEnd` | `update-session-log` |
| not copied | `record-edit`, `card-record-gate`, `questions-gate` |

- To block: exit 2 **and** a decision: `hookSpecificOutput.permissionDecision: "deny"` (or `"ask"`) before a tool, `decision: "block"` with `reason` at `Stop`.
- To add text: `hookSpecificOutput.additionalContext`.
- The payload names the agent (`agent_type`), so `judge-bash-guard` and `artifact-ownership` work per role.
- Time is in **milliseconds**, 60000 if not given. A hook with `async: true` cannot block.
- Give each entry a `name`: that is how the setup finds its own.

```json
{ "hooks": { "PreToolUse": [ { "matcher": "^run_shell_command$",
  "hooks": [ { "type": "command", "name": "guard-destructive", "command": ".qwen/hooks/guard-destructive.sh", "timeout": 30000 } ] } ] } }
```

Check the tool's name in `matcher` against one real payload.

## Idempotency

A second run changes nothing. In `QWEN.md` only the text between the `generated` markers is ours. In `settings.json` only the entries with the setup's `name` are replaced; every other key is the person's.

## Also

`/task`, `/delegate`, `/recall` and the big sweeps: [`_orchestration-sync.md`](../_orchestration-sync.md).
