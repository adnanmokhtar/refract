---
purpose: The usability floor with its numbers, breakpoints and lint setup. Read for a UI audit or when setting up the checks.
---

# UI principles, in full

What `.claude/rules/ui-principles.md` leaves out.

- **Targets:** WCAG 2.2 SC 2.5.8 (Minimum), Level **AA**, is 24×24 CSS px, or a Spacing / Inline / Equivalent exception. 44×44 is SC **2.5.5**, Level **AAA**: the house design target (iOS HIG 44pt, Material
  48dp), never reported as an AA failure.
- **Labels and errors:** "Save changes", "Send invite", not "Submit" or "Yes". "Phone must be 10 digits — you entered 9.", not "Invalid input."
- **Hover** content opens on click too, with `aria-expanded`. A wizard uses steps, never nested modals.
- **Breakpoints:** 320, 768, 1280+; another only when the design demands it.
- **Undo toast** 5 seconds, or type DELETE to confirm.

## Enforcement

- Lint: `eslint-plugin-jsx-a11y` (React), `eslint-plugin-vuejs-accessibility` (Vue; NOT `eslint-plugin-vue-a11y`, last published 2019), `@angular-eslint/template/accessibility` (Angular).
- `@storybook/addon-a11y` per component; axe-core or Lighthouse for contrast; a Lighthouse CI a11y budget gates PRs; visual regression (Playwright, Chromatic) on critical pages.
- Lint and axe do not cover the whole floor. The manual lane (tab order, screen reader, reduced motion, offline, 320px reflow) is `a11y-quick-check`'s runbook.
