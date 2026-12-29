---
description: "Makes a new repo that boots from an idea or an ai/ideas brief: ranked stacks to choose from, the official scaffolder, architecture, a look, one real first page. Refuses a folder that already holds a project (/setup-project). A feature: /add-feature."
compatibility: Needs an empty or missing destination, git, and one JS package manager (pnpm, npm, bun, yarn). It stops three times for an answer; --no-prompt runs it unattended. A stack it does not know is researched first, never made up.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /scaffold-project "<idea, or ai/ideas/<YYYYMMDD>-<slug>.md>"

The official scaffolders make the project; you add the architecture, the look and one real first page.

By case: [`scaffold-project-full.md`](../templates/snippets/scaffold-project-full.md) (`.claude/templates/snippets/`, else
`~/.claude/templates/snippets/`); open only the section named here.

| Flag | Does |
|---|---|
| `--name=<repo>` · `--into=<path>` | The name (default: from the idea) · the folder (default: `./<name>`) |
| `--stack=<key>` | Skip the first gate: `nextjs-saas` `vite-react-spa` `nuxt-shop` `sveltekit-app` `astro-marketing` `expo-mobile` `nest-api` |
| `--no-prompt` | Pass every gate with option 1; the first commit's message says so and names each choice |
| `--dry-run` | Print the plan of gate 3 and stop. Nothing is written |
| `--no-install` | Offline: files only. The report says **not validated** |
| `--no-claude-orchestration` | Do not print the setup hand-over at the end |

## 1. Before

- The destination is empty or absent. Otherwise **stop**; there is no overwrite. An existing project is `/setup-project --refresh` or `--enhance`.
- `git` and a package manager exist: the one the person names, else `pnpm`.
- No network and no `--no-install`: stop and say so.

**Read the idea.** From a `/refine-prompt` file, sections 5 (in), 6 (out), 12 (scale and budget), 13 (look) and 17 (left for this command). "Must use" and "not Vercel" are hard: an option
that breaks one is not offered. From a plain sentence, ask five things at once (what it is, who uses it, how many, what is fixed, the look) and
save the answers as `ai/ideas/<YYYYMMDD>-<slug>.md` once the scaffolder has run. Say back the domain, users, scale and limits.

## 2. Three gates

Each is one message and one wait.

**Gate 1, the stack.** Three options, best first. For each: why it fits, what works on day one, what to watch, the monthly cost at this size, and how hard it is to leave
([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 4). The simpler one wins a tie. No service the brief does not need.

### Stack presets

| Shape | 1 | 2 | 3 |
|---|---|---|---|
| Site, blog (`static-content`) | Astro + MDX | Next.js, static | SvelteKit |
| SaaS (`saas-fullstack`) | Next.js + Drizzle + Postgres + Better Auth | Next.js + Prisma + Postgres + Clerk | SvelteKit + Drizzle + Postgres + Better Auth |
| Store (`commerce-fullstack`) | Next.js + Drizzle + Postgres + Stripe + Better Auth | Medusa + Next.js front | Shopify Hydrogen, on Shopify only |
| Live, chat (`realtime-fullstack`) | Next.js + Convex | Next.js + Supabase | SvelteKit + PartyKit |
| Data (`data-fullstack`) | Next.js + tRPC + Drizzle + Postgres + TanStack Table | Vue + Vite + tRPC | SvelteKit + Postgres |
| Phone app (`mobile-app`) | Expo + Convex or Supabase | Flutter | Tauri, over an existing web app |
| Internal tool (`internal-tool`) | SvelteKit + Drizzle + Postgres + Better Auth | Next.js, the same | Refine, mostly CRUD |
| API (`api-only`) | Hono + Drizzle + Postgres | Fastify, the same | NestJS + Postgres |
| Library (`library`) | tsdown + Vitest + Changesets | tsup, the same | unbuild, the same |

Payment only when the brief sells, with a provider that serves its country.

**Gate 2, architecture and look.** Layered for most; modular (`src/modules/<feature>/`) for a SaaS that will grow; handlers, services, repositories for an API; atomic for a site. The look depends on who judges it:

- **An identity**, for a site, a store, a phone app, and any public front page. Sheet § *Identity*.
- **The neutral kit**, for the screens behind a login. Sheet § *Neutral kit*.

Every script the product ships has a typeface that covers it (Inter has no Arabic, Hebrew, Thai or CJK), and each locale sets `lang` and `dir`. Arabic body text is 17px or more and never letter-spaced.

**Gate 3, the plan.** Look versions up now. **Pin the newest version every tool around it supports**, not the newest there is
(`npm view <tool> peerDependencies` for the type checker, linter and plugins). A package marked `deprecated` is replaced.

```
Project / folder:   <slug> / <path>
Stack:              <choice, with versions>
Architecture:       <layered | modular | service | atomic>
Look:               <identity: idea · faces per script · colours · imagery> | <neutral kit, hue>
First page:         <front page | sign-in and dashboard>
Locales:            <each, with lang, dir and its typeface>
Database / hosting: <…> / <…>
CI:                 lint, types and tests on every PR
```

Nothing is written before "go".

## 3. Build

1. **The official scaffolder, in the empty folder**, before any file of yours. Run `--help` first: flags change.

   | Stack | Command |
   |---|---|
   | Next.js | `pnpm create next-app@latest . --ts --tailwind --eslint --app --src-dir --import-alias "@/*" --disable-git --yes` |
   | Vite | `pnpm create vite@latest . --template react-ts` (or `vue-ts`) |
   | SvelteKit | `pnpm dlx sv create . --template minimal --types ts --no-add-ons --install pnpm` |
   | Nuxt | `pnpm create nuxt@latest .` |
   | Astro | `pnpm create astro@latest . --template basics --install --no-git --yes` |
   | Expo | `pnpm create expo-app@latest . --template default` |
   | Hono | `pnpm create hono@latest . --template nodejs` (or `cloudflare-workers`) |
   | NestJS | `pnpm dlx @nestjs/cli new . --strict` |
   | Medusa | `pnpm dlx create-medusa-app@latest <slug>` (makes its own folder) |
   | Hydrogen | `pnpm create @shopify/hydrogen@latest` |
   | Refine | `pnpm create refine-app@latest .` |
   | Flutter | `flutter create . --org <reverse domain> --platforms=ios,android` |
   | Tauri, over the web app | `pnpm add -D @tauri-apps/cli && pnpm tauri init` |

   Not exit 0: show its output and stop.
2. **Git.** `git init` if it did not, then add what `.gitignore` lacks:

   ```bash
   printf '%s\n' node_modules '.env*' '!.env.example' dist build coverage .DS_Store '.claude/dev-server.*' .claude/playwright/ .claude/backups/ ops-local/ >> .gitignore
   ```
3. **The look**: its tokens (spacing, colours, radius, type), light and dark, then the components. Use the stack's own component kit where it has one (React: shadcn/ui; Vue: shadcn-vue; Angular: Angular Material; Flutter: Material 3), and add only the components the first page uses.
4. **The folders** of the chosen architecture, holding only what the first page needs. No empty trees.
5. **The database**, when there is one: the client, the first tables, the first migration, against a **local** database.
6. **The first page.** With an identity: the front page, with the brief's sections, real copy in every locale, and real licensed images or a composition that needs none.
   No grey boxes. Behind a login: sign-up, sign-in, forgot password, and a dashboard with a real empty state. Sheet § *Sign-in and dashboard*.
7. **Checks**: unit and browser tests (one real test each), lint, format, a pre-commit hook, and `.github/workflows/ci.yml`.
8. **No secret in a file.** `.env.example` names every variable; say which ones the person fills in.

Phone, API, library and Astro projects differ: sheet § *By stack*.

## 4. Prove it

In order. A failure is fixed or reported, nothing after it is claimed, and nothing built is deleted.

1. Lint, types, unit tests: exit 0. A library also builds and its `dist` imports.
2. The dev server answers 200 within 60 seconds.
3. The first page in a browser, each locale, at 390px and 1440px: its heading, `lang`, `dir`, no sideways scroll, no grey placeholder, no console error. Look at the screenshots.
4. Behind a login: sign up, land on the dashboard, sign out, and the dashboard is refused.
5. The sign-in code gets one fresh read-only `Task` reader: sessions, cookies, reset tokens, unprotected routes.
6. `git add -A`, check that no `.env` is staged, and commit `chore: scaffold via /scaffold-project`.

## 5. Record and hand over

Only after § 4 passes: `README.md` (what it is, how to run it), `ai/status.md`, `ai/dynamic/changelog.md`, one short decision per real choice in `ai/decisions/` (`0001-stack.md`, `0002-architecture.md`,
`0003-design-system.md`, `0004-database.md`, `0005-auth.md`, `0006-deployment.md`; skip what does not apply), and `ai/dynamic/next-features.md`: section 5's features in build order, section 6 under "Not now". Commit them.

```
SCAFFOLDED: <slug>, <path>
Stack / look:  <…>
Checks:        lint ✓  types ✓  tests ✓ <n>  server ✓ :<port>  first page ✓ <locales>  sign-in ✓ | n/a
Not validated: <what, and why>
You fill in:   <variables in .env.local>
Anchoring:     PENDING (runs inside /setup-project --create)

Orchestration: PENDING — type this in the new project:
  cd <dest> && claude
  /setup-project --create          # --no-adapters if you use no other AI tool here

Then: /add-feature "<first feature>"
```

**A person types `/setup-project`.** Never start it, or its scripts, from here. When the brief asks to impress, also offer `/art-direct --studio` for the front page, once setup is installed.
