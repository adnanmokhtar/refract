# Lanes of design-token-audit

Versions come from the lockfile. Two live sources for the same axis are themselves a finding.

| Lane | Tokens live in | Bypassed by |
|---|---|---|
| Tailwind 4 | CSS `@theme { --color-*: …; --spacing: … }`, `@theme inline`; runtime values in `:root`, `.dark`, `[data-theme]` (`p-4` = 4 × `--spacing`) | `bg-[#1e40af]`, `p-[13px]`; default-palette `text-blue-500` when the theme is semantic |
| Tailwind 3 | `tailwind.config.*` `theme`, `theme.extend` | the same |
| CSS custom properties | `:root`, theme blocks, a tokens partial | hex, `rgb()`, `oklch()`, px in rules |
| SCSS, Less | a `_tokens.scss` or `variables.less` partial | a literal; a local `$x: #…` outside the partial |
| DTCG 2025.10, Style Dictionary | `*.tokens.json` (`$value`, `$type`); the build output | as the output's lane |
| CSS-in-JS (styled-components, Emotion, vanilla-extract, Panda, UnoCSS) | the `ThemeProvider` object; `createTheme`, `createGlobalTheme`; `defineTokens`, `defineSemanticTokens` | literals in template literals and style objects |
| Library theme (MUI, Chakra, Mantine, Vuetify, PrimeVue, Angular Material) | `createTheme`, `createSystem`, `extendTheme`, the theme file | `sx={{ color: '#…' }}`; the raw scale (`theme.palette.blue[500]`) where a semantic role exists |
| React Native, NativeWind | a `theme.ts`; NativeWind's Tailwind config | `StyleSheet.create({ color: '#…' })` |
| Flutter, Compose, SwiftUI | `ThemeData`, `ColorScheme`; `MaterialTheme`; `*.xcassets` colour sets | `Color(0xFF…)`, `Color.fromARGB`, `Color(red:…)` outside the theme files |

## Lint rules worth running

Only if the project, or this run in a scratch folder, installs the rule. Never cite a plugin absent from both. Versions read 2026-10-05.

| Rule | Classes |
|---|---|
| stylelint 17.16.0 core `color-no-hex`, `function-disallowed-list` (`rgb`, `rgba`, `hsl`, `hsla`, `oklch`), `declaration-no-important` | §1, §5 |
| `scale-unlimited/declaration-strict-value` 1.12.1 (peer stylelint ≥ 16 ≤ 17) on `/color$/`, `fill`, `stroke`, `z-index`, `font-size`, spacing and radius properties, `ignoreValues: currentColor, transparent, inherit, initial, unset` | §1, §4, §10 |
| `eslint-plugin-tailwindcss` 4.4.0 `no-arbitrary-value`; `eslint-plugin-better-tailwindcss` 4.8.0 `no-unknown-classes` (closed theme), `no-restricted-classes`, `no-deprecated-classes` | §2, §5, §7, §8 |
| `vue/no-static-inline-styles`; `@angular-eslint/template/no-inline-styles` | §3 |
| `@typescript-eslint/no-deprecated` 8.71.0: typed lint, needs `parserOptions.projectService`; flags uses of `@deprecated` exports | §7 |
| `@ast-grep/cli` 0.45.3: one rule per (native element, system export) pair (grep 6 builds them) | §6 |
