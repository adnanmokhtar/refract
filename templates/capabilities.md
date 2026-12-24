---
artifact: capabilities-index
purpose: Which capability file to open, and when. Never load them all.
imported-by: commands/setup-project.md (orchestrator)
---

# Capabilities

Open one only in its case.

| Open | When |
|---|---|
| `templates/capabilities/1-versioning-migration.md` | `--upgrade`, `--diff`, or a version stamp that is behind |
| `templates/capabilities/2-health-telemetry.md` | writing telemetry or a health figure (Phase 5.4b) |
| `templates/capabilities/3-schema-validation.md` | `--validate-schemas` |
| `templates/capabilities/4-failure-catalog.md` | writing or reading `ai/failures/` |
| `templates/capabilities/5-fixtures-factories.md` | `--with-factories`, or a factory library in the dependencies |
| `templates/capabilities/6-multi-language.md` | `--lang=ar`, or `$LANG` says Arabic |
| `templates/capabilities/7-conversational-wizard.md` | `--wizard` |

The words track, signal, domain, pack and adapter: `templates/appendices.md` § Appendix F.
