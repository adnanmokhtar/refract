---
artifact: capability-1-versioning-migration
purpose: "Version stamps: where they are written, who compares them, what a breaking pack change owes."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 1. Setup versions and migration

- **Source**: every pack, business domain and technical signal has a `_version.json` (`version`, `kind`, `name`, `min_setup_command`);
  Phase 4.0 refuses one without it. A `deprecated: true` is a warning.
- **Stamp**: Phase 4.0 writes `## Setup version` in the project's `.claude/codebase-profile.md`: the setup command's version, and one line
  per pack, domain, signal and adapter. No stamp means that drift cannot be told: say so, do not guess a version.
- **Compare**: Phase 5.6 and `/setup-project --diff` (read-only). Nothing checks at session start.

`--diff` prints, per source behind: `<name>  <stamped> → <current>`, what was added, changed or removed (from its `CHANGELOG.md`), whether it
is BREAKING, and the line `To apply: /setup-project --refresh`.

A major version means that something a project may name was renamed or removed. **No phase migrates a pack**: the changelog entry names the old
name and the new one, and `--diff` repeats it, because the project's own files that name the old one are changed by hand. The setup's own
migration is `scripts/migrate-setup.sh` (`templates/phases/phase-1-detect-mode.md`, UPGRADE).
