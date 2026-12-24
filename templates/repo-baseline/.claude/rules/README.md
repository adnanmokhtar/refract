---
paths:
  - ".claude/rules/**"
---

# Rules: two tiers

One thing decides the tier: `paths:` in the frontmatter.

**Always-loaded, no `paths:`.** Claude Code loads every such `.md` here at launch, in subfolders too, imported by `CLAUDE.md` or not. It costs tokens in every session, so keep it for what shapes all work, 250 words at most: `read-before-write.md`, `read-codebase-deeply.md`, `think-simplify-surgical.md`, `code-quality.md`, `engineering-baseline.md`. Removing an import unloads nothing: add `paths:` or delete the file. `scripts/check-rule-budget.sh` in Refract guards the total.

**Path-scoped.** It loads when Claude reads a file its globs match; the `inject-path-rules.sh` hook adds it before an edit too, once per session. Most stack and domain rules belong here.

```yaml
---
paths:
  - "**/migrations/**"
  - "**/*.tsx"
---
```

- The key is `paths:`. Claude Code does not read `globs:`, so a rule with only that loads in every session.
- Globs: `**` any depth, `*` one segment, `**/`, `/**`, literal paths.
- Example here: `migration-safety.md`.
- Turn the injection off: `touch .claude/.no-path-rules`.
