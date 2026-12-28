<!-- Composed into the `id=rule-imports` managed block of a target project's CLAUDE.md by
     scripts/wire-rule-imports.sh, and only when ~/.claude/scripts/build-graph.py is on disk.

     It is a template, not a string in that script, because `lint-setup-contracts.sh` R13 forbids a
     runtime string rooted at a literal `~/.claude/scripts/`; written into another repo, that is
     the only path right on every machine.

     Four lines is the whole budget: this loads every turn. Details stay in .claude/GUIDE.md. -->

## Before changing a shared file

`python3 ~/.claude/scripts/build-graph.py --corpus=project --repo=. --who-breaks <path>`
answers "what breaks if I change this" from resolved imports, without opening a file —
the total and the per-hop shape first. An empty answer means NO EDGE RESOLVED, never
"safe to change". See `.claude/GUIDE.md` for `--neighbors`, `--path` and `--central`.
