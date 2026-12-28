# Claude Code

Docs: https://code.claude.com/docs/en/overview

This is the source. Setup writes these files first; every other tool's files are made from them. Never add a rule, command, agent or skill to another tool without writing it here first.

## Target files

| File | Holds |
|---|---|
| `CLAUDE.md` | the project's rules, loaded in every session |
| `.claude/settings.json` | permissions, and which hook runs when |
| `.claude/commands/<name>.md` | a command, typed as `/<name>` |
| `.claude/agents/<name>.md` | an agent |
| `.claude/skills/<name>/SKILL.md` | a skill, with any files it needs beside it |
| `.claude/rules/<name>.md` | a rule |
| `.claude/hooks/<name>.sh` | a hook |

`AGENTS.md` is not written here: the [`codex`](../codex/adapter.md) page owns it and runs second.

## File formats

- **`CLAUDE.md`**: plain markdown, under 200 lines. Point at `ai/` and `.claude/rules/`; do not copy them in.
- **Command**: `description` in the frontmatter; the text is the prompt. `$ARGUMENTS` is what the person typed.
- **Agent**: `name`, `description`, `tools`, `model`; the text is its instructions. With no `model` it uses the session's.
- **Skill**: `name`, `description`; the text is the steps.
- **Rule**: plain markdown. With `paths:` (a list of globs) it loads only when a matching file is touched. With none it loads every time.
- **Hook**: a shell script that can be executed (`chmod +x` after a copy).
- **`settings.json`**: `hooks` by event, and `permissions` with `allow` and `deny`.

**Which model**: `opus` for hard thinking only (design, security, schema); `sonnet` for reviewers and most agents; `haiku` for small mechanical ones. Setup warns when more than five agents use `opus`.

## Where the files come from

1. The chosen packs: `~/.claude/templates/packs/<pack>/`.
2. What the project is about: `~/.claude/templates/domains/<signal>/`.
3. The base: `~/.claude/templates/repo-baseline/.claude/`.
4. Real paths and names from `.claude/codebase-profile.md` put into the text.

## Full artifact translation

Nothing to translate here. For a rule with `paths:`, each tool gets the globs word for word:

| Tool | How |
|---|---|
| Cursor `globs:`, Windsurf `activation_mode: glob`, Continue `globs:`, Copilot `applyTo:` | the tool's own field |
| Codex, Qwen, Kimi, Cline | the `inject-path-rules` hook |
| OpenCode, Gemini, Aider | no way to scope it: name the rule in the main file and say so under "Driver-dependent safety" |

The other pages say what each tool does with commands, agents, skills and hooks. [`_registry.md`](../_registry.md) has them side by side.

## Hooks

[`_hooks.md`](../_hooks.md) says what each does.

| Event | Hooks |
|---|---|
| `PreToolUse` | `guard-destructive`, `guard-irreversible`, `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lane`, `test-lock`, `judge-bash-guard`, `artifact-ownership`, `card-record-gate`, `questions-gate`, `inject-path-rules`, `inject-blast-radius` |
| `PostToolUse` | `post-edit-check`, `format-on-save`, `auto-test`, `record-edit` |
| `UserPromptSubmit` | `recall-inject` |
| `SessionStart` | `session-start` |
| `SubagentStop` | `persist-verdict`, `persist-review` |
| `PreCompact` | `precompact-handoff` |
| `Stop` | `verify-gate`, `readers-gate`, `update-session-log` |
| `Notification` | `notify` |

Turned on by a file: `.claude/.auto-test`, `.claude/.recall`. Turned off by a file: `.claude/.no-test-lane`, `.claude/.no-guard-irreversible`.

## Idempotency

Above `<!-- GENERATOR END -->` a file is ours and is written again; below it is the person's. In `settings.json`, write the base and put the person's own entries back. Never touch what a person owns once it exists: `ai/decisions/*.md`, `ai/status.md`, `ai/dynamic/*`.
