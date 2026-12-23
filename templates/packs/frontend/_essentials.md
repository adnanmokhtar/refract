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

What `/setup-project --minimal` copies. Standard mode copies the whole pack.

- **agents:** `ui-architect` designs, `ui-reviewer` checks.
- **commands:** `add-component` and `add-page`, the two ways UI is made.
- **skills:** `visual-check` looks at the real page; `dev-server-start` is what it needs. The scanners come with standard mode.
- **rules:** `frontend-principles` always applies. `i18n` needs an i18n library, `migration-frontend` a migration: standard mode, by their triggers.
- **ai-patterns:** `rendering-strategy`, `forms`, `data-fetching`: every app meets them. The others depend on the app (login, live data, long lists).
- **Accessibility:** `scripts/detect-tracks.sh` selects ui-ux whenever frontend is selected, so `@ux-reviewer` is there. Without ui-ux the judge is `@accessibility-auditor` (standard mode); `lenses/a11y.md` serves `@code-reviewer`.
