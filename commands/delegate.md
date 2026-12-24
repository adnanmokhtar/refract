---
description: "Hand ONE bounded coding task to a different AI coding CLI, then review its diff. Use ONLY when the person names another tool to do it: \"have Codex do this\", \"delegate to Cursor\", \"run it through Aider\", \"get a second opinion from another CLI\", \"use the cheap CLI's quota\". Not for a plain \"implement X\" (/do), not because the repo has an adapter for that tool, not to set a tool up (/setup-project-adapters)."
kind: command
pack: orchestration
version: 2.0.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /delegate <task> [--to=<cli>] [--read-only] [--gate=<cmd>] [--model=<id>] [--session=<id>] [--max-rounds=<N>] [--files=<globs>] [--allow-dirty] [--timeout=<dur>] [--dry-run] [--plan]

Another CLI, in its own process, edits this working tree. You write the brief, re-run the gates, read the diff.
The person commits. The mechanical half is [`delegate-relay.sh`](../scripts/delegate-relay.sh)
(`~/.claude/scripts/`; `--help` is the authority on its flags).

This page is all one ordinary run needs. The rest is [`delegate-full.md`](../templates/snippets/delegate-full.md)
(`.claude/templates/snippets/`, else `~/.claude/templates/snippets/`); open only the section the case names:

| Case | Section |
|---|---|
| `--session=`, or how each CLI is launched | § *Implementers* |
| `--read-only` | § *Read-only* |
| `--max-rounds` above 1 | § *Rework rounds* |
| non-zero exit, moved HEAD, empty diff, a field you do not know | § *When a run goes wrong* |
| testing the relay | § *Exercising the relay itself* |

## Four rules a run never breaks

1. **The diff is the deliverable.** A real process edits a real tree. A sub-agent of this session is not a delegation.
2. **Never commit, stage, push or move HEAD.** Not the relay, not the implementer, not you. The `git` shim on the implementer's
   PATH is a speed bump: the no-commit clause and your review are the control.
3. **The implementer's report is a claim.** Repeat none of its numbers until you re-ran the gate.
4. **Say what a CLI cannot enforce.** `unverified` and `null` are answers; never round them up to "read-only ✓".

A read-only flag is not isolation: every implementer runs as this user, with this user's credentials. A task that must not touch
the machine needs a container.

## Flags

| Flag | Effect |
|---|---|
| `--to=<cli>` | `claude` `codex` `cursor-agent` `opencode` `aider` `cline` `gemini` `kimi` `qwen` `copilot`. **The relay calls it `--implementer=`** and refuses `--to=`. |
| `--gate=<cmd>` | A real command of the project; repeatable. The implementer runs it, then you do. |
| `--model=<id>` | Required for `opencode`, optional elsewhere. |
| `--read-only` | A diagnosis or second opinion in the CLI's own read-only mode; exit 5 when it has none. |
| `--files=<globs>` | Scope written in the brief. Not a permission boundary. |
| `--allow-dirty` | Go on with a dirty tree; what was already dirty is not blamed on the implementer. |
| `--timeout=<dur>` | Default `30m`; on expiry the process tree is killed and a result is still written. |
| `--session=<id>` | Resume an earlier run with a delta brief, on the five CLIs the relay can resume. |
| `--max-rounds=<N>` | Up to N rounds of dispatch and review. Default 1, at most 3. Yours: the relay has no such flag. |
| `--dry-run` | Print CLI, arguments, brief and git baseline; launch nothing. |
| `--plan` | Write the brief to `.claude/plans/` and stop ([`plan-flag.md`](../templates/snippets/plan-flag.md)). Never sent to the relay. |

## 1. Bound it

1. **One task, one reviewable diff.** Two deliverables, or an "and then": stop and split. No done condition you could check: narrow
   it, or `/refine-prompt` first. A diff nobody would honestly read is too big. A plan file from any `--plan` run is a valid task.
2. **Pick the CLI.** `--to=` wins. Else `delegate-relay.sh --list`: one installed → use it; several → one question naming
   them; none → stop and say what was looked for. Never do the work yourself instead. An adapter in the repo is not an
   installed CLI.
3. **Know the gates.** Read them from the project's own config. None found: ask, or run without and say so under
   `Not validated:`. Never invent one: it teaches the implementer to invent a pass.

## 2. Write the brief

The other process has none of this conversation. A stranger must be able to do the task from the brief alone. You write:

1. **Task**: one deliverable, in the person's words.
2. **In scope, out of scope**: paths. "Do not touch X" beats "focus on Y".
3. **Constraints**: every rule that matters, copied from this chat and from the repo's `CLAUDE.md` / `AGENTS.md`.
4. **Done when**: something you can check afterwards.

The relay adds the gates, the report to print at the end, the no-commit clause, and repo, branch, HEAD and scope. No secret goes in:
the brief is saved to disk and read by a third party. Name the `.env` key, never its value.

**Phase 3.5, `--plan` only:** write it to `.claude/plans/delegate-<slug>-<YYYYMMDD-HHmm>.md`, print the path, the Plan ID and one
line, and exit. Nothing is launched.

## 3. Dispatch

```bash
bash ~/.claude/scripts/delegate-relay.sh --implementer=codex --brief=<file> --gate="npm test"
```

It blocks until the run ends, then leaves `brief.md`, `delegate.diff`, `result.json` and logs in `.claude/delegate/<ts>-<impl>/`,
which ignores itself in git. Exit codes: `0` ran · `1` failed, timed out or moved HEAD, result written · `2` usage · `3` CLI missing
or not runnable · `4` not a git tree, or dirty · `5` read-only refused · `6` the relay's own repo · `9` internal guard.

On 4, 5 and 6 nothing was launched. Do not reach for `--allow-dirty`, `--accept-unenforced` or `--allow-self` to get past one: say
what was refused, and let the person choose.

## 4. Review (the step people skip)

| # | Gate | When it fails |
|---|---|---|
| G1 | git tree, clean or declared dirty, not the relay's own repo | exit 4 or 6 |
| G2 | the CLI is on PATH and answers `--version` | exit 3 |
| G3 | read-only asked → `enforced` | exit 5 |
| G4 | the brief has task, scope, constraints, done condition, and gates or a line saying none | you stop before dispatch |
| G5 | **HEAD did not move** | the run failed, however good the diff: `violations: ["implementer-moved-head"]` |
| G6 | every gate re-run **by you**, on this tree | not re-run counts as not run |
| G7 | the whole diff read against the brief, changed tests first | name what you did not read |

- **Changed tests first**: a deleted case, a loosened assertion or a skip explains many a green gate.
- `touchedFiles` against the scope: a file nobody asked for is a finding.
- **Success with an empty diff is a failure**, usually a refused permission: read `stdout.log`.
- The diff is too big to read honestly: say so before anyone lands it, and propose a narrower run.
- A finding carries its `path:line`. Rework goes in a new brief that you write, never the implementer's own account of what went wrong.

Append one line to `ai/_history.md` (create it with `# Task history`):
`<iso> /delegate <cli> "<task>" → <status> · <N> files · <sessionId|->`.

## 5. Report

```
/delegate "extract the retry duplication in src/clients/ into one helper" --to=codex --gate="npm test"

Implementer:   codex            (installed: claude, codex, aider)
Mode:          write
Status:        completed · exit 0 · 4m12s
HEAD:          1255112 (unchanged) ✓
Touched:       4 files  (+96 / -134)
Session:       01J8… (resume with --session=01J8…)
Diff:          .claude/delegate/2026-08-20-1431/delegate.diff

Gates (re-run by me, not by the implementer):
  npm test     ✓ 84/84
Findings:      none | <path:line — what is wrong>
Not validated: no lint gate was passed; typecheck not run.
Nothing is staged; nothing is committed. Read the diff before you commit it.
```

`Not validated:` is on every report and never empty because the gates were green.

## Exercising the relay itself

Only in a throwaway repo, never this one: the recipe is [`delegate-full.md`](../templates/snippets/delegate-full.md) § *Exercising the relay itself*.
