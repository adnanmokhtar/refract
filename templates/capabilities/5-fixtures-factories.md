---
artifact: capability-5-fixtures-factories
purpose: "Test factories and fixtures per detected business domain."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 5. Fixtures and factories

Runs with `--with-factories`, or when the project already has a factory library (fishery, factory_boy, FactoryBot, Faker, ExMachina). A
business domain may ship `factories.md`; none does today. With the flag its absence is an error, otherwise a warning (Phase 4.0): then
write from the entities in the code and say so.

A domain's `factories.md` lists its entities with their required fields, and the fixtures worth having: one record per status, two tenants for
isolation, the edge cases of its money. In Phase 4.4b:

- An entity that is in the code gets `test/factories/<entity>.factory.<ext>` in the project's own test style, base classes and ORM.
- One that is not is listed in `ai/business-domain.md` as not built. Never write a factory for it.
- **Fixtures NEVER hold real personal data**, masked production rows included: generated values only.
