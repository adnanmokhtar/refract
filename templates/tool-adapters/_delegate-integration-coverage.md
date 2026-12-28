# `/delegate` in each tool

How a run goes: `commands/delegate.md`. How each CLI is launched: `templates/snippets/delegate-full.md` § Implementers.

Two separate roles. **Host** runs `/delegate`: it needs a shell, and must wait up to 30 minutes for the relay, then read `result.json`. **Implementer**: its CLI gets the task; the program must be on the PATH and logged in. A tool set up in the repo is not an installed CLI.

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
2. The brief has the task, its scope in and out, the rules that matter, and how to tell it is done. No secret goes in it.
3. **Nobody commits**: not the relay, the implementer or the host. HEAD moved means the run failed, however good the diff.
4. The implementer's report is a claim: the host runs the gates again and reads the diff.
5. Read-only has two answers, `readOnly.enforcement` and `readOnly.violation`. `unverified`, `unenforceable` and `null` are said as they are, never as "read-only". A CLI with no read-only mode is refused (exit 5) unless the person accepts it.
6. A dirty tree stops the run unless the person passes `--allow-dirty`.
7. The report always has the `Not validated:` line.
8. All flags of `commands/delegate.md` stay. The relay calls the CLI `--implementer=`, not `--to=`. `--plan` and `--max-rounds` belong to the host and are never sent to the relay.

## Install

`scripts/delegate-relay.sh` in `~/.claude/scripts/`. A run's files are in `.claude/delegate/<time>-<cli>/`, which ignores itself in git.

A host with no shell: say which part is missing, print the exact relay line for the person, and never report a run that did not happen.

A new tool: a row, with what shows that it can run a shell. A new implementer is added in the relay (`KNOWN_IMPLEMENTERS`, `impl_profile`, `impl_argv`), not here.
