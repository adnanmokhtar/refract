# OpenCode

Docs read: 2026-12-28 · https://opencode.ai/docs/agents · https://opencode.ai/docs/commands · https://opencode.ai/docs/skills · https://opencode.ai/docs/plugins · https://opencode.ai/docs/config · https://opencode.ai/docs/instructions · https://opencode.ai/docs/permissions · https://opencode.ai/docs/tools · https://opencode.ai/docs/migrate-v1 · https://opencode.ai/docs/build/plugins/migrate-v1 · https://opencode.ai/docs/build/plugins/server

It has no rules by path. It reads `AGENTS.md`, and one in a sub-folder once it reads a file there. This page is for V2: **a V1 plugin does not run in V2**.

## Target files

| File | Who writes it |
|---|---|
| `.opencode/commands/<name>.md`, `.opencode/agents/<name>.md`, `.opencode/skills/<name>/SKILL.md` | `apply-adapter-sync.sh` |
| `opencode.json` | you. A legacy one with our `commands` or `_generator` key: § Idempotency |
| `.opencode/_setup-project-meta.json` | you: our own notes (`_generator`, `_version`, `_generated_at`) |
| `.opencode/plugins/guardrails.ts` | you, from § Hooks |
| `AGENTS.md` | the [`codex`](../codex/adapter.md) page |

## File formats

`opencode.json` needs only `{ "$schema": "https://opencode.ai/config.json" }`: `AGENTS.md` is found without it. `instructions` adds files that load in every session: add a rule file only when `AGENTS.md` does not say it. Every other key is the person's.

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
- **Agents**: run in the background, in their own session. A judge's shell runs only commands that read.
- **Skills**: copied whole; `@<name>` loads one by hand. OpenCode also reads `.claude/skills/`; the copy in `.opencode/` wins.
- **Rules**: those in `AGENTS.md`; the rest is in `.claude/rules/`.

## Hooks

A plugin is a file in `.opencode/plugins/`. What each must keep: [`_hooks.md`](../_hooks.md).

| V2 hook | Hooks |
|---|---|
| `ctx.tool.hook("execute.before")` (`shell`) | `guard-destructive`, `guard-irreversible`, `test-lane`, `test-lock` |
| the same (`edit`, `write`, `patch`) | `pre-edit-guard`, `secret-scan`, `module-boundaries`, `test-lock`, `artifact-ownership` (main session only) |
| `ctx.tool.hook("execute.after")` | `post-edit-check`, `format-on-save`, `auto-test`, `inject-blast-radius` (text goes into `event.result`) |
| `ctx.session.hook("context")` | `session-start`: run it once, then push the same text to `event.system` each time |
| `ctx.session.hook("compaction")` | `precompact-handoff` |
| `ctx.event.subscribe()`, `session.idle` | `notify`, `update-session-log`, and `verify-gate` as a report: it cannot stop the finish, so `.husky/pre-commit` and CI run it |
| by hand | `readers-gate`: `python3 .claude/scripts/card-file.py team --base=<base>` before the report. `inject-path-rules`: name the rule in `AGENTS.md` |
| not copied | `record-edit`, `card-record-gate`, `questions-gate`, `judge-bash-guard`, `persist-verdict`, `persist-review`: no agent name or agent-stop event is documented |

To block, throw an error with the reason. A tool hook cannot ask: block an irreversible step and the person runs it.

```ts
import { Plugin } from "@opencode/plugin"
import { spawnSync } from "node:child_process"

export default Plugin.define({
  id: "refract.guardrails",
  async setup(ctx) {
    const run = (hook: string, tool_input: object) => {
      const r = spawnSync(`.opencode/hooks/${hook}.sh`, { cwd: ctx.location.project.directory,
        input: JSON.stringify({ tool_input }), encoding: "utf8", timeout: 10_000 })
      if (r.error || r.status === 2) throw new Error(r.stderr || `${hook} did not run`)
    }
    await ctx.tool.hook("execute.before", (event) => {
      const i = event.input as Record<string, string>
      if (event.tool === "shell") run("guard-destructive", { command: i.command })
      if (event.tool === "write") run("pre-edit-guard", { file_path: i.path, content: i.content })
    })
  },
})
```

`patch` sends everything in `patchText`. For V1 (1.18.29 or later) as well, export `{ ...Plugin.define(…), async server() { return { "tool.execute.before": … } } }`; there the shell is `bash`. The docs do not name `shell`'s command field (`i.command` here): try one blocked command first.

## Idempotency

In `opencode.json` only the setup's `instructions` entries change. In the plugin, only the setup's handlers are replaced.

A legacy file: move its `commands` into `.opencode/commands/` and its `_generator` keys into the notes file.

## Also

`/task`, `/delegate`, `/recall` and the big sweeps: [`_orchestration-sync.md`](../_orchestration-sync.md). `/delegate` to OpenCode needs `--model=`.
