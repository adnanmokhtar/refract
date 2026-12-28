# Qwen Code

Docs read: 2026-12-28 · https://raw.githubusercontent.com/QwenLM/qwen-code/main/docs/users/ + `features/{rules,skills,sub-agents,commands,hooks,headless,memory}.md`, `configuration/settings.md` · https://qwenlm.github.io/qwen-code-docs/en/users/features/rules/

The closest to Claude Code.

## Target files

| File | Who writes it |
|---|---|
| `.qwen/commands/<name>.md`, `.qwen/agents/<name>.md`, `.qwen/skills/<name>/SKILL.md` | `apply-adapter-sync.sh` |
| `.qwen/rules/<name>.md`, one per rule with `paths:` | you |
| `QWEN.md` | you |
| `.qwen/settings.json` | you, the `hooks` key only |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page; loads by itself |

Never touch `~/.qwen/`.

## File formats

`QWEN.md` loads beside `AGENTS.md`, so keep it to this:

```markdown
<!-- managed-by: qwen-adapter -->
<!-- generated:start -->
# <Project>

The project and its rules are in `AGENTS.md`. Commands: type `/<name>`.
<!-- generated:end -->
```

- **A command**: `description`, then the text; `{{args}}` is what the person typed. `git/commit.md` is `/git:commit`.
- **An agent**: `name`, `description`, `tools`. The script copies Claude Code's `tools:` line: rewrite its names to `read_file`, `grep_search`, `glob`, `edit`, `write_file`, `run_shell_command`. **Without `tools` it gets every tool**; `disallowedTools` takes some away.
- **A skill**: `name` and `description`. `allowed-tools` is ignored; the field is `allowedTools`.
- **A rule**: Claude Code's format, `paths:` included. It loads only in a trusted folder.

An old `.toml` command with the same name: ask which to keep.

## Full artifact translation

- **Commands, agents, skills**: copied by the script. Agents can start agents, five levels deep (`model.maxSubagentDepth`).
- **Rules**: with `paths:`, copy to `.qwen/rules/`. The others are in `AGENTS.md`; a copy would load twice.
- **Side by side**: `qwen -p "<prompt>"`, one per row. `scripts/_parallel-tool-config.sh` adds `--print`, which is not in the docs.

## Hooks

In `.qwen/settings.json`, key `hooks`. Read [`_hooks.md`](../_hooks.md) for what each must keep.

| Qwen event (matcher) | Hooks |
|---|---|
| `PreToolUse` (`^run_shell_command$`) | `guard-destructive`, `guard-irreversible` (`ask`), `test-lane`, `test-lock` |
| `PreToolUse` (`^(edit\|write_file)$`) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership` (main session only: no `agent_id`), `inject-blast-radius` |
| `PreToolUse` in the judge's own frontmatter, `hooks:` | `judge-bash-guard`; needs a trusted folder |
| `PostToolUse` | `post-edit-check`, `format-on-save`, `auto-test` |
| `SessionStart` | `session-start` |
| `SubagentStop` | `persist-verdict`, `persist-review` |
| `PreCompact` | `precompact-handoff` |
| `Stop` | `verify-gate` |
| `Notification` | `notify` |
| `SessionEnd` | `update-session-log` |
| by hand | `readers-gate`: `python3 .claude/scripts/card-file.py team --base=<base>` before the report names who reads the change |
| not needed | `inject-path-rules`: `.qwen/rules/` does it |
| not copied | `record-edit`, `card-record-gate`, `questions-gate` |

- To block: exit 2 with the reason on stderr, **or** exit 0 with JSON: `hookSpecificOutput.permissionDecision: "deny"` before a tool, `decision: "block"` at `Stop`. `"ask"` needs exit 0.
- To add text: `hookSpecificOutput.additionalContext`.
- **A hook that fails or runs out of time lets the action through**: give every guard `onFailure: "block"`.
- Time is in **seconds**, 60 if not given.
- The person must approve project hooks, again after each change: say so in the report.
- Give each entry a `name`; the setup finds its own by it.

```json
{ "hooks": { "PreToolUse": [ { "matcher": "^run_shell_command$",
  "hooks": [ { "type": "command", "name": "guard-destructive", "command": ".qwen/hooks/guard-destructive.sh", "timeout": 30, "onFailure": "block" } ] } ] } }
```

## Idempotency

A second run changes nothing. In `QWEN.md` only the text between the `generated` markers is ours; in `settings.json`, only entries with the setup's `name`.

## Also

`/task`, `/delegate`, `/recall` and the big sweeps: [`_orchestration-sync.md`](../_orchestration-sync.md).
