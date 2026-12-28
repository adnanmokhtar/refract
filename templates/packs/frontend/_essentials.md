---
track: frontend
purpose: Client-side UI development, design, implement, and verify pages/components.
essentials:
  agents: [ui-architect, ui-reviewer]
  commands: [add-component, add-page]
  skills: [visual-check, dev-server-start]
  rules: [frontend-principles]
  ai-patterns: [rendering-strategy, forms, data-fetching]
---

# Frontend: essentials manifest

What `/setup-project --minimal` copies: what every app meets. Standard mode copies the whole pack, with `i18n` and `migration-frontend` by their triggers.

**Accessibility:** `scripts/detect-tracks.sh` selects ui-ux whenever frontend is selected, so `@ux-reviewer` is there. Without ui-ux the judge is `@accessibility-auditor` (standard mode); `lenses/a11y.md` serves `@code-reviewer`.
