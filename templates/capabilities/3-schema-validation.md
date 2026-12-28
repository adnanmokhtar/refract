---
artifact: capability-3-schema-validation
purpose: "What --validate-schemas does today, and what no script checks."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 3. Schema validation: not built

`--validate-schemas` checks that the JSON configs parse (Phase 5.4), nothing more. The schemas in `templates/schemas/` are reference shapes
that no phase or hook of the setup runs; which of them a script uses is in `templates/schemas/README.md`. The report says "Schema validation:
skipped (not implemented)", never "passed". The gate that does run is `audit-setup.sh`: files present, and consistent with each other.

A missing schema is a warning (`SCHEMA_MISSING <adapter>`), never a halt.
