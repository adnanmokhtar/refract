---
description: "Searches what this project wrote down in ai/ (lessons, failures, ADRs, patterns, archives) for words and answers with path:line. For \"have we tried this before?\", before planning in an area already worked on. Read-only."
kind: command
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# /recall <query> [--kind=] [--owner=] [--since=] [--limit=] [--format=]

```bash
python3 ~/.claude/scripts/pack-search.py "$QUERY" --catalog=memory --repo-root="$PWD" --limit="${LIMIT:-8}"
```

Without `--catalog=memory` it searches the framework's packs instead. One package of a monorepo: `--repo-root=<package-dir>`. No `ai/` folder: say so and stop. No Bash or no script: search `ai/` for the query's words and their variants, `ai/failures/_index.md` first, and say it was done that way.

| Flag | Effect |
|---|---|
| `--kind=<k>[,<k>]` | `memory-failure`, `-correction`, `-learning`, `-pattern`, `-decision`, `-adr`, `-drift`, `-interaction`, `-convention`, `-runbook`, `-archived`, `-session`, `-note` (each with `memory-` in front) |
| `--owner=<o>[,<o>]` | where it came from: `learnings`, `feedback-learned`, `failures`, `decisions`, `patterns`, `runbooks`, `conventions`, `audits`, `sessions` |
| `--since=<YYYY-MM-DD>` | you apply this to the rows that come back, so raise `--limit`; keep undated rows and say they are undated |
| `--limit=N`, `--top=N` | default 8, at most 25 |
| `--format=text\|json\|paths` | `paths` prints bare `path:line` |

Print the rows (score, kind, owner, `path:line`, first words), then **open each one before you use it**: a row is a pointer. It matches words, not meaning: no hit → other words before you say nothing is there. `ai/conventions.md` gives only its must, never and always lines, and `.claude/skills/<field>-facts/SKILL.md` pages are not in the index: open the field's own.

Empty memory: `no memory captured yet`; `/learn-from-task` fills it. Never invent a row.

End with `## What to do next`: DO NOW (read every failure and correction hit before writing code there), REVIEW (drift, decisions, archives), OPTIONAL. Stale hits: `/audit-knowledge`. No match: one line, "nothing in project memory matches".

`touch .claude/.recall` turns on `.claude/hooks/recall-inject.sh`: the same search on each prompt, the three best pointers added. It never blocks, and does nothing without `jq` and `python3`.
