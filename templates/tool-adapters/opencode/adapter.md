# OpenCode

Docs: https://opencode.ai/docs/config · https://opencode.ai/docs/agents · https://opencode.ai/docs/commands · https://opencode.ai/docs/skills · https://opencode.ai/docs/plugins

It has commands, agents and skills in its own folders, and hooks as TypeScript plugins. It has no rules by path. It reads `AGENTS.md`.

## Target files

| File | Who writes it |
|---|---|
| `.opencode/commands/<name>.md`, `.opencode/agents/<name>.md`, `.opencode/skills/<name>/SKILL.md` | `apply-adapter-sync.sh` |
| `opencode.json` | you. A legacy one with a `commands` or `_generator` key will not start: § Idempotency |
| `.opencode/_setup-project-meta.json` | you |
| `.opencode/plugins/guardrails.ts` | you, from § Hooks |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

## File formats

`opencode.json`:

```json
{ "$schema": "https://opencode.ai/config.json", "instructions": ["AGENTS.md"] }
```

- OpenCode **refuses to start** on a key it does not know. Write only `$schema` and `instructions`. `provider` and `model` are the person's: keep them exactly, and pin no model unless they ask. Add `plugin` only for an npm plugin.
- Our own notes (`_generator`, `_version`, `_generated_at`) go in `.opencode/_setup-project-meta.json`, never in `opencode.json`.
- Every file in `instructions` loads in every session. Do not list whole folders (`.claude/rules/*.md`, `ai/patterns/*.md`). Add one rule file only when it matters every time and `AGENTS.md` does not say it.

A command: `description`, `agent: build` or `agent: plan`, then the text. It takes `$ARGUMENTS`, `$1`, `` !`command` `` for a command's output, `@file` for a file.

An agent: `description`, `mode: subagent`, `tools` as a record (`write: false`), `model` as `<provider>/<model>`.

## Full artifact translation

- **Commands**: written by the script. It drops the fields only Claude Code knows and adds `agent:`. `build` can edit; `plan` cannot. If it chose `plan` for a command that writes, put `agent: build` in the source command and run it again.
- **Agents**: written by the script, called as `@<name>`. A read-only agent keeps `write`, `edit` and `bash` off. It has no list of what an agent may run in the shell, so an agent that needs only tests still gets the whole shell: say so in § Driver-dependent safety.
- **Skills**: copied whole. The model opens one when its description fits the work.
- **Rules**: those in `AGENTS.md`; the rest is opened from `.claude/rules/` when needed.
- **Side by side**: a session works in order. `scripts/<command>-parallel.sh` starts one OpenCode run per row.

## Hooks

A plugin is a file in `.opencode/plugins/`. Read [`_hooks.md`](../_hooks.md) for what each must keep.

| OpenCode event | Hooks |
|---|---|
| `tool.execute.before` (`bash`) | `guard-destructive`, `guard-irreversible`, `test-lane`, `test-lock` |
| `tool.execute.before` (`edit`, `write`) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership` (main session only), `inject-blast-radius` |
| `tool.execute.after`, `file.edited` | `post-edit-check`, `format-on-save`, `auto-test` |
| `session.created` | `session-start` |
| `session.idle` | `notify`, `update-session-log`, and `verify-gate` as a report: it cannot stop the finish, so `.husky/pre-commit` and CI run it |
| by hand | `readers-gate`: `python3 .claude/scripts/card-file.py team --base=<base>` before the report names who reads the change |
| `experimental.session.compacting` | `precompact-handoff` |
| by hand | `inject-path-rules`: name the rule in `AGENTS.md` |
| not copied | `record-edit`, `card-record-gate`, `questions-gate`, `judge-bash-guard`, `persist-verdict`, `persist-review`: the event names no agent, and there is no agent-stop event |

To block, throw an error: its text is the reason the model reads. There is no "ask", so an irreversible step is blocked and the person runs it.

```ts
import type { Plugin } from "@opencode-ai/plugin"
import { spawnSync } from "node:child_process"

const run = (hook: string, tool_input: object) => {
  const r = spawnSync(`.opencode/hooks/${hook}.sh`, { input: JSON.stringify({ tool_input }), encoding: "utf8" })
  if (r.status === 2) throw new Error(r.stderr)
}

export const Guardrails: Plugin = async () => ({
  "tool.execute.before": async (input, output) => {
    if (input.tool === "bash") run("guard-destructive", { command: output.args.command })
    if (input.tool === "write") run("pre-edit-guard", { file_path: output.args.filePath, content: output.args.content })
  },
})
```

Plugins run inside OpenCode, so a slow one stops the whole session: give each script a short time limit. The project's plugins load last.

## Idempotency

A second run changes nothing. In `opencode.json` only the setup's `instructions` entries change; every other key stays as it was, byte for byte. In the plugin, only the setup's handlers are replaced.

A legacy file: move its `commands` into `.opencode/commands/` and its `_generator` keys into the notes file, then remove them.

## Also

`/task`, `/delegate`, `/recall` and the big sweeps: [`_orchestration-sync.md`](../_orchestration-sync.md). `/delegate` to OpenCode needs `--model=`.
