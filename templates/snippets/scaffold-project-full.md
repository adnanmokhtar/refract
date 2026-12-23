---
purpose: The parts of /scaffold-project a run needs only for its case — a visual identity, the neutral kit, the sign-in and dashboard screens, and what differs for phone, Astro, API and library projects. commands/scaffold-project.md names the section to open.
---

# /scaffold-project: by case

Read only the section [`scaffold-project.md`](../../commands/scaffold-project.md) named.

## Identity

For anything people judge by its look. Write it from the brief with
[`studio-process.md`](../packs/ui-ux/references/studio-process.md): Step 1 items 2 and 5 (one feeling; one idea drawn from the brand's name, place,
material or history) and Step 3's rules for type, colour and photos. Gate 2 shows:

```
Idea:     <one line; with another brand's logo on it, it stops making sense>
Type:     display <face, why> · text <face> · per script <e.g. Arabic display and text>
Colour:   base <hex> · ink <hex> · action <hex, buttons only> · accent <hex, never a button>
Shape:    <radius, lines and grid in one line>
Imagery:  <licensed stock with one grade | a composition that needs no photo> · the shoot it needs later
```

- It lives in the tokens, over the same Tailwind and component kit. Not a new library.
- Arabic has its own display and text faces, never the Latin face's fallback.
- Fonts are self-hosted (`@fontsource*` or files), cut to the characters used where a face only sets headlines.
- Each image keeps its source and licence in `0003-design-system.md`. A block that waits for a photo shoot says so once and still looks finished.
- Colours pass 4.5:1 for text and 3:1 for controls before the gate, not after.

## Neutral kit

For screens behind a login.

| Part | Default |
|---|---|
| Base | Tailwind 4: `@tailwindcss/vite` in Vite, Astro, SvelteKit and Nuxt; `@tailwindcss/postcss` in Next.js. No `autoprefixer`, no `tailwind.config.js` |
| Components | React: shadcn/ui. Vue: reka-ui (or shadcn-vue). Svelte: bits-ui (or shadcn-svelte). Messages: `sonner`, or the kit's own |
| Icons | lucide, in the framework's package |
| Type | Inter Variable, JetBrains Mono for code, and a text face for each script Inter lacks |
| Spacing | 8pt grid, with a 4px half step |
| Radius | 6, 8 and 12px |
| Colours | Named by job: background, text, muted, border, accent, success, warning, danger, info. Light and dark by CSS variables, no flash on load |
| Hue | Ask for one, as 0–360 or a colour name. Default 220 for SaaS, 12 for commerce, 160 for finance, 280 for creative tools |

Add only the components the first page uses. The rest come with the first screen that needs them.

## Sign-in and dashboard

- **Auth library**: the one chosen at gate 1. Better Auth: email with password, and one social provider if the brief names it. Clerk: its own components.
  `lucia` is deprecated; do not start a project on it.
- Pages: sign-up, sign-in, forgot password, reset password. Guard the private routes on the **server**; a check in the client is only for looks.
- The forgot-password answer is the same whether the address exists or not. With no mail provider yet, the link is written to the local log only,
  and the report says so.
- Every form: a label per field, an error that names the field and the fix, a loading state, keyboard use.
- **Dashboard**: side navigation (Home, Settings, Account) that also works on a phone, the person's name, sign-out, and one empty state for the first
  feature with its one action. No made-up numbers or charts.

## By stack

**Expo.** The dev command is `pnpm start`. Style with NativeWind or Tamagui. NativeWind 4 needs Tailwind 3 or the version its `peerDependencies`
name: read them before you install. The tokens live in the theme object, light and dark. § 4's browser checks run on the web target or a simulator; say which one ran.

**Flutter.** `flutter create .`. Material 3, `ColorScheme.fromSeed`, a type scale and spacing constants as the tokens. `flutter analyze` and `flutter test` are the
checks.

**Astro.** No sign-in by default. Astro 7 sees an AI agent and moves `astro dev` and `astro preview` to the background, so a browser test that starts plain
`astro preview` fails as "exited early". Start it with `astro preview --ignore-lock`; stop one left behind with `astro preview stop` or `astro dev stop`.

**API only.** No look and no pages. In their place: a health route, one real route with its validation and error shape, an OpenAPI file made from the code,
and an example client that calls it in the tests.

**Library.** No server, no database. One exported function with its test, `pnpm build`, and a test that imports the built `dist` as a user would
(both module formats, if it ships both).

**A stack not in the table.** Research it before gate 1 closes: its official scaffolder, current version, and how it tests and deploys, each with its source.
What you could not confirm is said at the gate.
