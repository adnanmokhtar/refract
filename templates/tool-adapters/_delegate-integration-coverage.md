# `/delegate` in each tool

`/delegate` hands one task to another AI coding CLI and brings back a diff. Open this page when you copy it to another tool. How a run goes is in `commands/delegate.md`; how each CLI is launched is in `templates/snippets/delegate-full.md` § Implementers.

A tool can have two roles, and they are separate:

- **Host**: it runs `/delegate`. It needs a shell, and it must wait up to 30 minutes for the relay and then read `result.json`.
- **Implementer**: its CLI gets the task. The program must be on the PATH and logged in. A tool set up in the repo is not an installed CLI.

| Tool | Host | Implementer CLI | What a copy must get right |
|---|---|---|---|
| Claude Code | yes | `claude` | from Claude Code itself pick another CLI: the point is a second tool |
| Cursor | yes | `cursor-agent` | a shell hook that fails closed can stop the relay: say so, do not get round it |
| Copilot | yes | `copilot` | a skill; as an agent, `tools:` must list the shell |
| Gemini | yes | `gemini` | start the relay with the agent's own shell tool, not with `!{}`, which asks each time |
| Qwen | yes | `qwen` | an agent form must list the shell tool in `tools:` |
| OpenCode | yes | `opencode` | `agent: build`. As implementer it needs `--model=` |
| Codex | yes | `codex` | the person may have to approve steps while it waits |
| Kimi | yes, in part | `kimi` | EXECUTE NOW in the skill; an agent needs `Bash` in `tools:`. As implementer it has no read-only mode |
| Windsurf | yes, never from CI | none | a skill in `.agents/skills/`; a background subagent is refused a command nobody approved before |
| Cline | not known: nothing here shows that it can run a shell command | `cline` | until it is known, the person runs the relay |
| Aider | no | `aider` | the person runs the relay in a terminal. The relay switches Aider's own commits off |
| Continue | no | none | write "not supported". It can still open the diff for review |

## What every copy keeps

1. The person chooses the CLI. One installed: use it. Several: one question. None: stop, and do not do the work in its place.
2. The brief has the task, what is in and out of scope, the rules that matter, and how to tell it is done. No secret goes in it.
3. **Nobody commits**: not the relay, not the implementer, not the host. HEAD moved means the run failed, however good the diff.
4. The implementer's report is a claim. The host runs the gates again and reads the diff.
5. Read-only has two answers, `readOnly.enforcement` and `readOnly.violation`. `unverified`, `unenforceable` and `null` are said as they are, never as "read-only". A CLI with no read-only mode is refused (exit 5) unless the person accepts it.
6. A dirty tree stops the run unless the person passes `--allow-dirty`.
7. The report always has the `Not validated:` line.
8. All flags of `commands/delegate.md` stay. The relay calls the CLI `--implementer=`, not `--to=`. `--plan` and `--max-rounds` belong to the host and are never sent to the relay.

## Install

`scripts/delegate-relay.sh` in `~/.claude/scripts/`. Each run leaves its files in `.claude/delegate/<time>-<cli>/`, which ignores itself in git, also in a repo that has no other `.claude/` files.

A host with no shell: say which part is missing, print the exact relay line, and let the person run it. Never report a run that did not happen.

A new tool: add a row, with what shows that it can run a shell. A new implementer is added in the relay (`KNOWN_IMPLEMENTERS`, `impl_profile`, `impl_argv`), not here.
