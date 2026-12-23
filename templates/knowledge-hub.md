---
artifact: knowledge-hub
purpose: Where to look up what Refract ships. A list copied here goes stale; the folders and registries do not.
imported-by: commands/setup-project.md (orchestrator).
---

# Where things are listed

| To find | Read |
|---|---|
| Tracks (packs) and what selects them | `templates/packs/_registry.md`; the five always-on: `phase-2-profile.md` § 2.6.a |
| What one pack ships | its folder, `templates/packs/<track>/` |
| Technical signals, their exact keys, what each ships | `templates/domains/_registry.md` |
| Business domains and their detection words | `templates/business-domains/_registry.md` |
| Regulatory overlays | `phase-4.2-apply.md` § 4.4b.1 |
| Tools, what each can do, where it reads from | `templates/tool-adapters/_registry.md`, then that tool's `adapter.md` |
| Models | `ai/references/models.md` in the target repo |

A key that has no folder is not a signal. A registry row marked reserved has no content yet: Phase 4.5 writes it into the project, and says so.

`ai/` holds no tool's or model's name as a requirement, so any tool can use it.
