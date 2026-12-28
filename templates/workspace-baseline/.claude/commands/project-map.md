---
description: Print the workspace registry, or find where a concept lives across the sibling repos. Read-only.
kind: command
pack: workspace-baseline
allowed-tools: [Read, Grep, Glob, Bash]
---

# /project-map ["<concept>"]

**No argument**: print the registry of `PROJECTS.md`.

**With a concept**: search every registered repo in parallel, then list repo, `file:line` and the line, and say which repos a change to it would touch.

- Only paths a search returned. No "likely lives at".
- "No matches" comes with the search command and the repos it covered.
