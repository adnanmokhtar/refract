---
purpose: The rare cases of /setup-project-adapters — a workspace's root files, how --plan and saved plans travel to other tools, and the hooks each tool can run. commands/setup-project-adapters.md holds an ordinary run and the list of files per tool; the detail for one tool is in templates/tool-adapters/<tool>/adapter.md.
---

# /setup-project-adapters: the rare cases

Read only the section you need. An ordinary run: [`setup-project-adapters.md`](../../commands/setup-project-adapters.md).

## Phase numbers used by other files

Phase 4.8 and 4.8.0 are that page's § 2–4 and its table; 4.8.1 is its § 4; 4.8-DEEP is
[`phase-4.8-deep.md`](../phases/phase-4.8-deep.md).

## Workspace root anchor shapes

In a workspace each sub-project gets its own full set, matched to its stack. The root gets thin files that point at them: no rules, agents or
skills of its own beyond the cross-repo commands.

`<workspace>/AGENTS.md`:

```markdown
# <workspace-name>
<one paragraph: what this workspace is>

## Sub-projects
- `api/` — <purpose> — see `api/AGENTS.md`
- `dashboard/` — <purpose> — see `dashboard/AGENTS.md`

## Cross-repo commands
- one line per file in the workspace's .claude/commands/

## Conventions
- A sub-project's own AGENTS.md decides for that sub-project.
- Commits stay per sub-project.
```

`<workspace>/opencode.json` (only keys its schema allows; the generator's own notes go in `.opencode/_setup-project-meta.json`):

```json
{
  "$schema": "https://opencode.ai/config.json",
  "instructions": ["AGENTS.md", "CLAUDE.md", "api/AGENTS.md", "dashboard/AGENTS.md"]
}
```

## `--plan` flag translation (Phase 3.5)

`--plan` works because the command's own text says "write the plan to `.claude/plans/` and stop". So the translation keeps that
section whole, and a command without it is **not** given one ([`plan-flag.md`](plan-flag.md) lists which have it).

| Tool | What to check |
|---|---|
| `opencode`, `cursor`, `copilot`, `continue`, `cline`, `windsurf`, `codex`, `kimi`, `qwen` | The translated command still has its plan section |
| `gemini` | The prompt tests `{{args}}` for `--plan` |
| `aider` | `CONVENTIONS.md` has a "Plan mode" section, and `read:` includes `.claude/plans/README.md` |

A saved plan is plain markdown: any tool can be told "implement per this plan". `/verify-plan` and `/execute-plan` are translated like any
command; outside Claude Code `/execute-plan` runs its steps one after the other. A spec in `specs/<date>-<slug>.md` travels the same way.

## Hooks per tool

The exact events, fields and time units are in each tool's `adapter.md` § Hooks; the scripts need a small wrapper, since every tool sends a
different payload.

| Runs hooks | Where |
|---|---|
| Fully (eight tools, for blocking an edit or a command) | Codex `.codex/hooks.json` · Gemini `.gemini/settings.json` · Qwen `.qwen/settings.json` · Copilot `.github/hooks/*.json` · Cursor `.cursor/hooks.json` · Cline `.clinerules/hooks/<Event>` and `.cline/hooks/<Event>.sh` · Windsurf `.devin/hooks.v1.json` · Kimi `~/.kimi-code/config.toml` (the person adds it) |
| In part | OpenCode `.opencode/plugins/*.ts` (`Plugin.define`) · Aider `lint-cmd` / `test-cmd`, after an edit only |
| Not at all | Continue: git hooks, `.continueignore`, and an always-on rule to read `ai/status.md` first |

Blocking is not the same as adding text to the model's context: which tools can do that is in
[`_memory-recall-coverage.md`](../tool-adapters/_memory-recall-coverage.md). `inject-path-rules.sh` is not translated where the tool scopes rules by path
itself (Cursor, Copilot, Windsurf, Continue, Cline, Qwen). Kimi needs it, if their version reads a hook's added context; else write the scoped
rule as a general one and say so.
