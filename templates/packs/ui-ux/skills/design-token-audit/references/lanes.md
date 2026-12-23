# Lanes of design-token-audit

Open only the heading of the styling lane you found. Versions come from the lockfile. Two live sources for the same axis are themselves a finding.

## Tailwind 4

- Tokens live in: `@theme { --color-*: …; --spacing: …; }` and `@theme inline { … }` in CSS; runtime values in `:root` / `.dark` / `[data-theme]`
- Used as: utilities derived from the namespace (`--color-brand` → `bg-brand`; `p-4` = 4 × `--spacing`)
- Bypassed by: `bg-[#1e40af]`, `p-[13px]`, `text-[14px]`; default-palette `text-blue-500` when the theme is semantic

## Tailwind 3

- Tokens live in: `tailwind.config.*` `theme` / `theme.extend`
- Used as: utilities
- Bypassed by: the same arbitrary values; a literal in the config's consumers

## CSS custom properties

- Tokens live in: `:root { --x: … }`, theme blocks, a tokens partial
- Used as: `var(--x)`
- Bypassed by: hex / `rgb()` / `oklch()` / px in rules

## SCSS / Less variables

- Tokens live in: a `_tokens.scss` / `variables.less` partial
- Used as: `$x` / `@x`
- Bypassed by: a literal, or a `$local: #…` defined outside the partial

## DTCG 2025.10 / Style Dictionary

- Tokens live in: `*.tokens.json` with `$value` / `$type`; the Style Dictionary build output
- Used as: the generated CSS / JS
- Bypassed by: as the output's lane

## CSS-in-JS (styled-components, Emotion, vanilla-extract, Panda, UnoCSS)

- Tokens live in: a `ThemeProvider` theme object; `createTheme` / `createGlobalTheme`; `defineTokens` / `defineSemanticTokens`; a `theme` key in the config
- Used as: `${p => p.theme.x}`, `vars.x`, token utilities
- Bypassed by: literals in template literals and style objects

## Component-library theme (MUI, Chakra, Mantine, Vuetify, PrimeVue, Angular Material)

- Tokens live in: `createTheme`, `createSystem`, `extendTheme`, the library's theme file
- Used as: `sx` / style props with theme keys
- Bypassed by: `sx={{ color: '#…' }}`; raw-scale access (`theme.palette.blue[500]`) where a semantic role exists

## React Native / NativeWind

- Tokens live in: a `theme.ts`; NativeWind's Tailwind config
- Used as: `StyleSheet` reading the theme; utilities
- Bypassed by: `StyleSheet.create({ color: '#…' })`

## Flutter · Compose · SwiftUI

- Tokens live in: `ThemeData` / `ColorScheme`; `MaterialTheme(colorScheme = …)`; `*.xcassets` colour sets
- Used as: `Theme.of(context)`, `MaterialTheme.colorScheme`, `Color("name")`
- Bypassed by: `Color(0xFF…)`, `Color.fromARGB`, `Color(red:…)` outside the theme files

## Lint rules worth running

Use the rule only if the project, or this run in a scratch folder, installs it. Never cite a plugin absent from both. Versions read 2026-10-05.

| Rule (version read 2026-10-05) | Classes |
|---|---|
| stylelint 17.16.0 core `color-no-hex`, `function-disallowed-list` (`rgb`, `rgba`, `hsl`, `hsla`, `oklch`), `declaration-no-important` | §1, §5 |
| `scale-unlimited/declaration-strict-value` 1.12.1 (peer stylelint ≥ 16 ≤ 17) on `/color$/`, `fill`, `stroke`, `z-index`, `font-size`, spacing and radius properties, `ignoreValues: currentColor, transparent, inherit, initial, unset` | §1, §4, §10 |
| `eslint-plugin-tailwindcss` 4.4.0 `no-arbitrary-value`; `eslint-plugin-better-tailwindcss` 4.8.0 `no-unknown-classes` (closed theme), `no-restricted-classes`, `no-deprecated-classes` | §2, §5, §7, §8 |
| `vue/no-static-inline-styles`; `@angular-eslint/template/no-inline-styles` | §3 |
| `@typescript-eslint/no-deprecated` 8.71.0 — typed lint, needs `parserOptions.projectService`; flags uses of `@deprecated`-tagged exports | §7 |
| `@ast-grep/cli` 0.45.3 — one rule per (native element, DS export) pair (grep 6 builds them) | §6 |
