# Project rules

These five rules load in every session, imported here or not (`.claude/rules/README.md`).

@.claude/rules/read-before-write.md
@.claude/rules/read-codebase-deeply.md
@.claude/rules/think-simplify-surgical.md
@.claude/rules/code-quality.md
@.claude/rules/engineering-baseline.md

The hooks in `.claude/settings.json`, the Stop gate and the `refract-gates` CI job enforce what a tool can check; a review checks the rest.

Start with `ai/_session-digest.md`. The whole `.claude/` surface: `.claude/GUIDE.md`.
