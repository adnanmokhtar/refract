---
artifact: capability-6-multi-language
purpose: "--lang: which files get the second language, and which never do."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 6. Setup in another language

`--lang=auto` takes, in order: the flag, `$LC_ALL`, `$LANG`, then the larger locale file in the repo, then `en`.

With `ar`, or another language:

- **Questions** are asked in it with the English under them, the wizard's too. A prompt in it is read the same way.
- **An opening note** in it, a few lines, goes above the English body of the docs people read: `CLAUDE.md`, `AGENTS.md`, `README`,
  `ai/README.md`. NEVER in a machine file (codebase profile, session digest, telemetry).
- **Code, comments, names and rules stay English.**
- The glossary in `ai/business-domain.md` carries both words for each term.
- `ar` adds the right-to-left rule to a frontend pack: `dir="rtl"` verified on `<html>`, logical spacing (`ms-*`, `me-*`), not `pl-*`, `pr-*`.
  The language says nothing about the law that applies: ask the market before adding an overlay.
