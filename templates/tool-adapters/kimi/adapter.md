# Kimi Code

Docs: https://www.kimi.com/code/docs/en/ · https://www.kimi-cli.com/en/customization/hooks.html

It has skills, subagents and hooks. A project cannot add a slash command: a command becomes a skill, typed as `/skill:<name>`. There are no rules by path. It reads `AGENTS.md`.

## Target files

| File | Who writes it |
|---|---|
| `.kimi/skills/<name>/SKILL.md`, one per command and per skill | `apply-adapter-sync.sh`; you add the EXECUTE NOW lines to a command's copy |
| `.kimi/subagents/<name>.yaml`, one per command and per agent | you |
| `.kimi/agent.yaml` | you |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

`~/.kimi/config.toml` is the person's. Never write it: show them the hooks to paste.

## File formats

**A skill.** `name` is `[a-z0-9-]`, at most 64 characters; `description` at most 1,024.

A command's skill has this right after the frontmatter. Without it Kimi reads the text as help and asks "what now?". Keep both comment lines: the sync script looks for them.

```markdown
<!-- EXECUTE NOW preamble: do not edit this block. -->
> You are running `<name>`. Do not describe it and do not ask what to do. Start now on what the person named (nothing named: the whole project). Go to the end or to a stop the text names. Report results.
<!-- /EXECUTE NOW preamble -->
```

**A subagent**, `.kimi/subagents/<name>.yaml`:

```yaml
description: <one line: what it does, when to use it>
system_prompt: |
  <for a command: the same EXECUTE NOW lines>
  <the text, whole>
tools: [read, write, shell]
```

| Source | `tools` |
|---|---|
| an audit, a review, a judge | `read` (add `shell` only if it must run tests) |
| a plan | `read`, `write` |
| a command that changes code; `/delegate`, `/recall`, `/task` | `read`, `write`, `shell` |

**`.kimi/agent.yaml`. Kimi does not find a subagent by itself: one that is not listed here never runs, and nothing says so.**

```yaml
version: 1
agent:
  extend: kimi:coder
  description: "Main agent for <project>"
subagents:
  <name>:
    path: ./.kimi/subagents/<name>.yaml
    description: "<the same line>"
```

If the person's `config.toml` names another agent file, list them there.

## Full artifact translation

- **Commands**: both forms. `/skill:<name>` for the person; the subagent when the main agent picks it by its description. A skill with the same name keeps the skill file; the command then has only the subagent.
- **Agents**: a subagent, and no skill. A subagent cannot start another one, so a command that starts agents runs them from the main session.
- **Skills**: copied whole, with no EXECUTE NOW lines and no subagent.
- **Rules**: those that matter every time are in `AGENTS.md`; the rest is opened from `.claude/rules/` when needed. Where the repo will lose `.claude/`, make each remaining rule a skill.
- **Side by side**: `scripts/<command>-parallel.sh` starts one `kimi --headless --prompt` per row.
- **An older setup** that made only skills or only subagents: `scripts/migrate-kimi-commands-to-subagents.py`, then `scripts/kimi-restore-skills-with-preamble.py`.

Kimi can also run a skill as a drawn flow (`type: flow` and a diagram, `/flow:<name>`). The setup does not write one.

## Hooks

`[[hooks]]` in the person's `~/.kimi/config.toml`. The feature is a beta. Read [`_hooks.md`](../_hooks.md) for what each must keep.

| Kimi event (matcher) | Hooks |
|---|---|
| `PreToolUse` (shell) | `guard-destructive`, `guard-irreversible`, `test-lane`, `test-lock`, `judge-bash-guard` (only if the payload names the agent) |
| `PreToolUse` (`Edit\|Write\|MultiEdit`) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership`, `inject-path-rules`, `inject-blast-radius` |
| `PostToolUse` | `post-edit-check`, `format-on-save`, `auto-test` |
| `SessionStart` | `session-start` |
| `SubagentStop` | `persist-verdict`, `persist-review` |
| `PreCompact` | `precompact-handoff` |
| `Stop` | `verify-gate` |
| by hand | `readers-gate`: `python3 .claude/scripts/card-file.py team --base=<base>` before the report names who reads the change |
| `Notification` | `notify` |
| `SessionEnd` | `update-session-log` |
| not copied | `record-edit`, `card-record-gate`, `questions-gate` |

- To block: exit 2, reason on stderr. There is no "ask".
- To add text: print it plain and exit 0. Kimi does not read Claude Code's JSON; it would show it.
- **A hook that fails or runs out of time lets the action through.** Time is in seconds, 30 if not given.
- These hooks run in **every** project the person opens. Each must do nothing when its script is not there.

```toml
[[hooks]]
event = "PreToolUse"
matcher = "Edit|Write|MultiEdit"
command = "[ ! -x .kimi/hooks/pre-edit-guard.sh ] || .kimi/hooks/pre-edit-guard.sh"
timeout = 10
```

Until the person pastes them, nothing is guarded: say so in the report and in § Driver-dependent safety.

## Idempotency

A second run changes nothing. A skill's own project text stays between its `project-specific` markers. The setup owns each subagent file and its own entries in `agent.yaml`; entries the person added stay.

## Also

`/task`, `/delegate`, `/recall` and the big sweeps: [`_orchestration-sync.md`](../_orchestration-sync.md).
