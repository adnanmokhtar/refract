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
- No `PROJECTS.md`: halt, there is no scope to search.
- A repo with no hit is printed as `(0 hits)`. "No matches" anywhere comes with the search command and the repos it covered.
- Say when the concept sits in one repo and the registry says that others should share it.
