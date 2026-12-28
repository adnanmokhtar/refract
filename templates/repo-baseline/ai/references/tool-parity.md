# What works in each AI tool

This project's instructions are written for Claude Code and copied into every other tool it uses. A tool runs what it has a native kind of file for; the rest is written as the nearest kind, or is missing.

✓ native · ~ partly, or written as another kind of file · no

| | Claude Code | OpenCode | Cursor | Aider | Continue | Cline / Roo | Windsurf | Copilot | Codex | Gemini | Kimi | Qwen |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Rules | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Rules by path | ✓ | no | ✓ | no | ✓ | ✓ | ✓ | ✓ | no | no | no | ✓ |
| Commands | ✓ | ✓ | ✓ | no | ✓ | ✓ | ~ as skills | ~ as skills | ~ as skills | ✓ | ~ as skills | ✓ |
| Agents | ✓ | ✓ | ✓ | no | ~ | ~ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Skills | ✓ | ✓ | ✓ | no | ~ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Hooks that can block | ✓ | ~ | ✓ | ~ | no | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `ai/` knowledge | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

## What to do about a gap

- **No agents:** the steps run one after the other in the same chat. A review by the one who wrote the code is not a review: start a new chat for it.
- **No commands (Aider):** ask for the command by name; its steps are in `CONVENTIONS.md`.
- **No blocking hook, or a partial one:** nothing stops an edit of a secret file, a lock file or a destructive command. Read the diff before you commit, and keep the same checks in CI.
- **No rules by path:** the rule is read every session, or only when a person names it.
- A tool too old for a native kind reads nothing from it: update the tool, then run `/setup-project-adapters`.

The files are generated. Change `.claude/`, then run `/setup-project-adapters`; an edit in a tool's own folder is replaced on the next run. Which model each tool uses: `models.md`.
