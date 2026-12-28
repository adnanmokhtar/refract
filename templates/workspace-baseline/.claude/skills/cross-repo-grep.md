---
name: cross-repo-grep
description: Search every repo registered in PROJECTS.md at once. Use when asked where a concept, field or endpoint lives across the system.
---

# cross-repo-grep

`"<pattern>"`, `--type ts` for one file type, `--in <repo>` for one repo.

1. Take the paths from `PROJECTS.md`. No file, no scope: halt.
2. `rg` in all of them in parallel; it respects each `.gitignore`.
3. Group by repo and list every hit as `path:line` with its line. Print a repo with none as `(0 hits)`; a count without its lines is not a result.
4. Say when a concept sits in one repo and the registry says that others should share it.
