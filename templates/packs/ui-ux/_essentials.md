---
track: ui-ux
purpose: Design-system architecture, UX review, and visual/interaction quality.
essentials:
  agents: [design-system-architect, ux-reviewer, ui-designer]
  commands: [design-review, enhance-ui, ui-sweep, redesign]
  skills: [ui-design-sweep, design-score, design-token-audit, motion-audit, a11y-quick-check, ui-state-scan, state-matrix, design-iterate]
  rules: [ui-principles]
  ai-patterns: [axis-catalog]
---

# UI/UX — essentials manifest

Files listed above are the minimal subset copied when `/setup-project --minimal` is used. Standard mode copies the whole pack.

- **agents**: design the system, review usability and WCAG, grade one screen. The specialists (`design-system-guardian`, `theme-specialist`, `ux-designer`, `creative-director`) come in standard mode; without `ux-designer`, `/add-feature` P3 records the skip.
- **commands**: the read-only audit, the full enhancement, the finish sweep, the rebuild of one page. In standard mode only: `design-first` (it routes to the others), `art-direct`, `ui-audit`, `clone-design`, `grab-site`, `add-theme-variant` (needs a multi-theme app), and `ui-crawl` with `ui-crawl-fix` (need Playwright and axe).
- **skills**: what the agents and commands above call. `design-canvas` and `chart-encoding-audit` come in standard mode.
- **rules**: the pack's single rule.
- **ai-patterns**: `axis-catalog` holds how to spot each of the 16 axes. The others depend on the project (dark theme, motion, RTL, theming, charts).
- **references** (`studio-process`, `design-system-catalog`): standard mode, with the commands that open them.
