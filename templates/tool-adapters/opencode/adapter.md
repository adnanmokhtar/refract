# OpenCode

Docs read: 2026-12-28 · https://opencode.ai/docs/agents · https://opencode.ai/docs/commands · https://opencode.ai/docs/skills · https://opencode.ai/docs/plugins · https://opencode.ai/docs/config · https://opencode.ai/docs/instructions · https://opencode.ai/docs/permissions · https://opencode.ai/docs/tools · https://opencode.ai/docs/migrate-v1 · https://opencode.ai/docs/build/plugins/migrate-v1 · https://opencode.ai/docs/build/plugins/server

No rules by path. It reads `AGENTS.md`, and one in a sub-folder once it reads a file there. This page is for V2: **a V1 plugin does not run in V2**.

## Target files

| File | Who writes it |
|---|---|
| `.opencode/commands/<name>.md`, `.opencode/agents/<name>.md`, `.opencode/skills/<name>/SKILL.md` | `apply-adapter-sync.sh` |
| `opencode.json` | you. A legacy one with our `commands` or `_generator` key: § Idempotency |
| `.opencode/_setup-project-meta.json` | you: our own notes (`_generator`, `_version`, `_generated_at`) |
| `.opencode/plugins/guardrails.ts` | you, from § Hooks |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

## File formats

`opencode.json` needs only `{ "$schema": "https://opencode.ai/config.json" }`: `AGENTS.md` is found without it. `instructions` adds files that load in every session: only what `AGENTS.md` does not say. Every other key is the person's.

A command: `description`, `agent: build` or `agent: plan`, then the text. It takes `$ARGUMENTS`, `$1` and `` !`command` ``. `@file` is not opened: write "read the file".

An agent: `description`, `mode: subagent`, `model` as `<provider>/<model>`, and `permissions`, a list where the last match wins. It can limit single shell commands:

```yaml
permissions:
  - { action: edit, resource: "*", effect: deny }
  - { action: shell, resource: "*", effect: deny }
  - { action: shell, resource: "git diff *", effect: allow }
```

The script writes these from `tools:`, and again as V1's `permission:` map: each version ignores the other's, V2 with a log line. The old `tools:` record stops nothing.

## Full artifact translation

- **Commands**: the script adds `agent:`. `build` can edit; `plan` cannot. `plan` on a command that writes: put `agent: build` in its source and run it again.
- **Agents**: in the background, in their own session. A judge's shell runs only commands that read.
- **Skills**: `@<name>` loads one by hand. OpenCode also reads `.claude/skills/`; the copy in `.opencode/` wins.
- **Rules**: those in `AGENTS.md`; the rest is in `.claude/rules/`.
- **`/task`, `/delegate`, `/recall`, the big sweeps**: [`_orchestration-sync.md`](../_orchestration-sync.md). `/delegate` to OpenCode needs `--model=`.

## Hooks

What each must keep: [`_hooks.md`](../_hooks.md).

[`guardrails.ts`](guardrails.ts) is ready, for V2 and for V1 from 1.18.29. The sync copies it to `.opencode/plugins/`. It reads `.claude/settings.json` at each call and runs the hooks listed there, the project's own included, so it is never edited: change the settings file.

| V2 | V1 | Hooks |
|---|---|---|
| `execute.before`: a refusal throws | `tool.execute.before` | shell: `guard-destructive`, `guard-irreversible`, `test-lane`, `test-lock`, `judge-bash-guard`, `agent-clock`, `questions-gate`, `card-record-gate`; edits: `test-lock`, `artifact-ownership`, `pre-edit-guard`, `secret-scan`, `module-boundaries`, `inject-path-rules`, `inject-blast-radius` |
| `execute.after`: text joins the result | `tool.execute.after` | edits: `record-edit`, `post-edit-check`, `format-on-save`, `auto-test` |
| `ctx.session.hook("compaction")` | `experimental.session.compacting` | `precompact-handoff` |
| not run | `session.idle` | `notify` |
| not run | not run | `session-start` (`instructions` loads that text), `update-session-log`, `persist-verdict`, `persist-review`; `verify-gate` (nothing can refuse a finish: `.husky/pre-commit` and CI run its checks); `readers-gate` by hand |

- OpenCode cannot ask in the middle of a call: what Claude Code would ask about is refused, and the person runs it.
- `agent_type` is known in V2 only, so in V1 `judge-bash-guard`, `artifact-ownership` and `agent-clock` do not know who is acting: the tester's page tells it its minutes.

Tried in OpenCode 1.19.5. V2's side ran against its published types, not inside V2.

## Idempotency

In `opencode.json` only the setup's `instructions` entries change. In the plugin, only the setup's handlers are replaced.

A legacy file: move its `commands` into `.opencode/commands/` and its `_generator` keys into the notes file.
