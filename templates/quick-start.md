---
artifact: quick-start
purpose: The rarer /setup-project flags, and which flag wins when two clash. The common ones are in the table of commands/setup-project.md.
imported-by: commands/setup-project.md (orchestrator), opened when a flag is not in its table or two flags clash.
---

# Flags

## The rarer ones

| Flag | Does | Default |
|---|---|---|
| `--minimal` | Copies only each track's `_essentials.md`, about a third. For a prototype or a first try. A later run without it adds the rest | off |
| `--wizard` | Asks step by step and shows real text at each step (`templates/capabilities/7-conversational-wizard.md`) | one block of questions |
| `--lang=<ar\|en\|auto>` | The language of the questions, and a short opening in it in the docs people read. Code and rules stay English. `auto` reads `$LC_ALL`, `$LANG` | `auto` |
| `--force-replace-all` | The pack version replaces every file with the same name, a person's changes included. The backup stays | off |
| `--force-keep-all` | No file that exists is changed | off |
| `--backup-dir=<path>` | REFRESH: where the backup goes | `.claude/backups/<time>/` |
| `--no-backup` | REFRESH: no backup, so no way back but git. Refuse it unless the person types it and says yes again at the plan | off |
| `--with-factories` | Test factories for each detected business domain; one without `factories.md` is then an error (`templates/capabilities/5-fixtures-factories.md`) | on when the project already has a factory library |
| `--no-telemetry` | No line in `.claude/_telemetry.jsonl`. That file never leaves the machine | off |
| `--include-incidents=<path>` | REFINE: also read postmortems. Customer names, money and blame are left out of what is written | git log only |
| `--include-runbooks` | REFINE: may write `ai/runbooks/<flow>.md` | off |
| `--plateau-delta=<N>` `--plateau-consumed=<F>` `--plateau-score=<N>` | REFINE: when to stop (`templates/phases/phase-5.5-quality.md`) | 2, 0.85, 80 |

No `--tools`: CREATE writes for Claude Code and `AGENTS.md`, every other mode detects the tools (`auto`). `--include` takes keys of `packs/_registry.md` and `domains/_registry.md`, not business domains: those come from the code or the prompt.

`--plan` belongs to the installed commands, not to this one: `templates/snippets/plan-flag.md`. Here the preview is `--dry-run`.

## When two clash

**Refuse, and say why:**

| Together | Why |
|---|---|
| `--create` with `--enhance`, `--refresh` or `--refine` | A setup is new or it is not |
| `--refine` with no setup in the repo | Nothing to deepen. Run it plain first |
| `--refine` with `--force-replace-all` | REFINE never touches what people wrote. A full reset is `--refresh --force-replace-all` |
| `--force-replace-all` with `--force-keep-all` | Opposites |
| `--force-keep-all` with `--refresh` | A refresh that changes nothing. They want `--enhance` |
| `--no-backup` without `--refresh` | Only REFRESH has this backup |
| `--include-incidents` or `--include-runbooks` without `--refine` | Only REFINE reads them |
| `--max-subagents` under 1 | 1 is allowed, and slow |

**One wins. Say which:**

| Together | What runs |
|---|---|
| `--enhance --refresh` | REFRESH. It does all that ENHANCE does |
| `--refresh --refine` | REFRESH. Offer `--refine` after it |
| `--enhance --refine` | ENHANCE, then REFINE, with one report |
| `--diff` or `--health` with a flag that writes | The one that only reads |
| `--minimal --enhance` on a full setup | ENHANCE. `--minimal` never shrinks it |
| `--minimal --refresh` | REFRESH with the essentials only. Warn that the setup gets smaller |
| `--refine --force-keep-all` | The project blocks are deepened. The rest is kept |
| `--max-subagents` outside REFINE | Ignored |

**Both apply:** `--dry-run` with anything (it only shows) · `--refine --minimal` · `--tools` with `--add-tool` · `--validate-schemas --refresh` (checked after the write) · a prompt with `--wizard` (it fills the first answer) · `--lang` in a workspace (every member gets it).

## After the setup

`/task` works from a tracker: put its keys in the repo's `.env`, then `scripts/detect-mcp.sh --apply`. Guide: `docs/TASK-PROVIDERS.md`.
