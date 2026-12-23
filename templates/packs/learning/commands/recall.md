---
description: "Search this project's ai/ memory (sinks, failures, ADRs, patterns, archives) with BM25; returns path:line pointers. Read-only."
kind: command
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# /recall <query> [--kind=] [--owner=] [--since=] [--limit=] [--format=]

"Have we tried this before?" Searches what this project wrote down and answers with addresses. It writes nothing. Use it before planning work in an area the project has touched, or when a correction feels familiar. It does not search the framework's own packs (`pack-search.py` without `--catalog=memory`).

```bash
python3 ~/.claude/scripts/pack-search.py "$QUERY" --catalog=memory --repo-root="$PWD" --limit="${LIMIT:-8}"
```

One package of a monorepo: `--repo-root=<package-dir>`. No `ai/` folder: say so and stop. No Bash or no script: search `ai/` for the query's words and their variants, `ai/failures/_index.md` first, and say it was done that way.

| Flag | Effect |
|---|---|
| `--kind=<k>[,<k>]` | `memory-failure`, `-correction`, `-learning`, `-pattern`, `-decision`, `-adr`, `-drift`, `-interaction`, `-convention`, `-runbook`, `-archived`, `-session`, `-note` (each with `memory-` in front) |
| `--owner=<o>[,<o>]` | where it came from: `learnings`, `feedback-learned`, `failures`, `decisions`, `patterns`, `runbooks`, `conventions`, `audits`, `sessions` |
| `--since=<YYYY-MM-DD>` | you apply this to the rows that come back, so raise `--limit`; keep undated rows and say they are undated |
| `--limit=N`, `--top=N` | default 8, at most 25 |
| `--format=text\|json\|paths` | `paths` prints bare `path:line` |

## Answer

Print the rows (score, kind, owner, `path:line`, first words), then **open each one before you use it**: a row is a pointer. The search matches words, not meaning: with no hit, try other words before saying nothing is there. `ai/conventions.md` gives only its must, never and always lines.

Empty memory: `no memory captured yet`, and `/learn-from-task` at the end of a session fills it. Never invent a row.

End with `## What to do next`: DO NOW (read every failure and correction hit before writing code there), REVIEW (drift, decisions, archives), OPTIONAL (nothing on a point you expected: `/learn-from-task` later). A pattern that has earned it: `/promote-pattern <name>`; a validated decision: `/promote-decision <id>`; stale hits: `/audit-knowledge`. No match: one line, "nothing in project memory matches".

## By itself

`touch .claude/.recall` turns on `.claude/hooks/recall-inject.sh`: it runs the same search on each prompt and adds the three best pointers. It never blocks, and does nothing without `jq` and `python3`.
