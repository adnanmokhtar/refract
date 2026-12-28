# The rules block in AGENTS.md

One short block of working rules that every tool reads. `apply-adapter-sync.sh` copies the lines between the two markers below into the project's `AGENTS.md`. Edit the block here, never in a project.

## The block

```markdown
<!-- discipline-enforcement:start -->
## How work is done here

Every task, with or without a command:

1. Told to run `/<name>`: read `.claude/commands/<name>.md`, or this tool's copy, whole. Then follow it.
2. Read the file you will edit and one or two siblings. Match them. Name only classes and paths you have read.
3. Two readings, or a contradiction: ask once, before code.
4. A claim cites a file, a test or an output, or says `GUESS:`.
5. Change only what was asked. Log other faults in `ai/dynamic/drift-log.md`.
6. Before changing a shared file: `python3 ~/.claude/scripts/build-graph.py --corpus=project --repo=. --who-breaks <path>`, or search its imports. An empty answer never means safe.
7. Effort follows the effect. Line: try it. Small: a short plan. Medium: list every place it reaches. Large: slices, plan reviewed first. An agent's page is `.claude/agents/<name>.md`, a skill's `.claude/skills/<name>/SKILL.md`: open it when its step comes.
8. Run the check before saying done. Never skip a test, lower a threshold or swallow an error. Then, code changed, committed or not: run `python3 .claude/scripts/card-file.py team --base=<the main branch>` and do what it prints, once, before your last message.
9. Stop for a person before a merge, a release, deleting data, a migration on shared data, or anything that exposes a secret.

Where things go: `.claude/` holds the setup and `.claude/plans/`; what you learn or report goes in `ai/`, in a folder that is already there.
- Decisions: `ai/decisions/<NNNN>-<slug>.md` (ADRs, append-only)

Read more only when needed: `ai/_session-digest.md` first, then `ai/README.md` for the rest; rules in `.claude/rules/`; which rule wins, `.claude/templates/governance/precedence.md`.
<!-- discipline-enforcement:end -->
```

## Where it goes

In `AGENTS.md`, after the project overview and before the architecture. The `codex` page writes that file for every tool.

| Tool | How it gets the block |
|---|---|
| `codex`, `opencode`, `cursor`, `copilot`, `cline`, `windsurf`, `kimi`, `qwen` | From `AGENTS.md`. No second copy in the tool's own files |
| `aider` | From `AGENTS.md`, listed under `read:` in `.aider.conf.yml` |
| `gemini` | From `AGENTS.md`, through the `@./AGENTS.md` line in `GEMINI.md` |
| `continue` | Copied to `.continue/rules/00-discipline.md`, `alwaysApply: true`: it does not read `AGENTS.md` |

## How it is updated

`apply-adapter-sync.sh --apply` merges three ways: the version the project was given, the project's edits, this one. A line the project deleted stays deleted; its own lines stay. It prints one of:

- `REFRESH`: written.
- `NO-OP`: nothing to change.
- `DEFER`: it cannot tell which version the project started from. Nothing is written; read both and merge by hand.
- `no <!-- discipline-enforcement:start --> markers`: `AGENTS.md` has no block. Paste it in the place named above.

`test-discipline-block-sync.sh` checks this. A rule for one project goes outside the markers.
