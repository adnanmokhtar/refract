# Claude Code

Docs read: 2026-12-28 · https://code.claude.com/docs/en/skills · https://code.claude.com/docs/en/sub-agents · https://code.claude.com/docs/en/memory · https://code.claude.com/docs/en/hooks · https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices

This is the source: write here first; every other tool's files come from it.

## Target files

`CLAUDE.md`, `.claude/settings.json` (permissions, and which hook runs when), `.claude/commands/<name>.md`, `.claude/agents/<name>.md`, `.claude/skills/<name>/SKILL.md`, `.claude/rules/<name>.md`, `.claude/hooks/<name>.sh`.

`AGENTS.md` is written by the [`codex`](../codex/adapter.md) page. Claude Code reads it only where there is no `CLAUDE.md`.

## File formats

- **`CLAUDE.md`**: under 200 lines. Point at `ai/`; do not copy it in.
- **Skill**: `description` says what it does and when to use it, in the third person, the key words first. All descriptions share 1% of the context; past that the least used lose theirs. The text: under 500 lines, key rules at the top (compaction keeps the first 5,000 tokens), detail in files linked straight from it.
- Only the person should start it: `disable-model-invocation: true`. Long output stays out of the chat: `context: fork`. It belongs to some files: `paths:`.
- **Command**: the older form of a skill. It still works with the same fields, except `name` and `paths`. New work is a skill, and a skill wins over a command of its name.
- **Agent**: `name` and `description` are required, or the file is skipped. `skills:` puts each skill's whole text in at the start, so list only what it needs every time. No `tools`: it gets all of them. No `model`: the session's.
- **Rule**: `paths:` is the only field read. Broken YAML makes the rule load every time.

**Which model** (ours, not in the docs): `opus` for design, security and schema, at most five agents; `sonnet` for most; `haiku` for small mechanical ones.

**Test a skill** in a fresh session, with it and without it: does it start when it should, and is the result better?

## Where the files come from

1. The chosen packs: `~/.claude/templates/packs/<pack>/`.
2. What the project is about: `~/.claude/templates/domains/<signal>/`.
3. The base: `~/.claude/templates/repo-baseline/.claude/`.
4. Real paths and names from `.claude/codebase-profile.md`.

## Full artifact translation

A rule's `paths:` go to each tool word for word:

| Tool | How |
|---|---|
| Cursor `globs:`, Copilot `applyTo:` (both one line, joined with commas), Cline and Qwen `paths:`, Windsurf `trigger: glob`, Continue `globs:` | the tool's own field |
| Codex, Kimi, Gemini | the `inject-path-rules` hook |
| OpenCode, Aider | name the rule in the main file and say so under "Driver-dependent safety" |

[`_registry.md`](../_registry.md) has the tools side by side.

## Hooks

What each does: [`_hooks.md`](../_hooks.md).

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

Above `<!-- GENERATOR END -->` is ours; below is the person's. In `settings.json`, write the base and put the person's entries back. Never touch: `ai/decisions/*.md`, `ai/status.md`, `ai/dynamic/*`.
