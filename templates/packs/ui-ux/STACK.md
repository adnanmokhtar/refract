# UI / UX pack — stack assumption

The pack works on any screen: web, native mobile, desktop. It expects:

- a component framework (Vue, React, Svelte, Angular, SwiftUI, Compose, Flutter);
- a component library and design tokens the project owns, named in its `_extracted-idioms.md`;
- an accessibility check: `axe-core` with the `wcag22aa` tag, a linter (`eslint-plugin-jsx-a11y`, `eslint-plugin-vuejs-accessibility`, `@angular-eslint/template`, Svelte's `a11y_*` warnings) or `@storybook/addon-a11y`. A Lighthouse score is not a conformance claim;
- an icon system with names for screen readers;
- visual regression on the main pages (Playwright, Chromatic, Percy, Loki).

A missing one lowers what can be proved, never what is checked: the row says `NOT RUN`.

## The same thing in each stack

| Vue 3 + PrimeVue + Tailwind (illustrated) | React + MUI / shadcn | Angular Material | SwiftUI | Compose | Flutter Material 3 | Substitution source |
|---|---|---|---|---|---|---|
| `<BaseModal>` (project shared) | `<AppModal>` | `<MatDialog>` | `.sheet { ... }` | `ModalBottomSheet` | `showModalBottomSheet` | shared modal |
| `<FormField>` wrapper | `<Field>` (formik / RHF) | `<MatFormField>` | `Form { TextField(...) }` | `OutlinedTextField` | `TextFormField` | form-field wrapper |
| `eslint-plugin-vuejs-accessibility` | `eslint-plugin-jsx-a11y` | `@angular-eslint/template/accessibility` | Accessibility Inspector | `Modifier.semantics` | `Semantics` widget | a11y lint / inspect |
| `:focus-visible` CSS | same | same | `.focusable()` modifier | `Modifier.focusable` | `Focus` widget | focus indicator |
| Tailwind / SCSS tokens | CSS Modules / styled-components | Material theme tokens | Asset Catalog colors | `MaterialTheme.colors` | `ThemeData` / `ThemeExtension` | design tokens |
| Playwright visual diff | same / Chromatic / Percy | same | XCUITest snapshots | Compose UI tests + Showkase | golden tests | visual regression |
| `@vueuse/i18n` | `react-i18next` / `formatjs` | `@ngx-translate/core` | `Localizable.strings` | string resources | `flutter_localizations` + ARB | i18n |

## Where the project's own names live

- `_extracted-idioms.md`: shared components (`<BaseDialog>`, `<AppButton>`, `<Field>`), icon library, form pattern.
- `_extracted-codebase.md § UI`: token folder, theme switch, locale tree.
