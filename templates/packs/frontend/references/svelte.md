# Svelte 5 and SvelteKit reference

> **Framework**: Svelte 5, SvelteKit 2 or later (read the installed major), Vite.
> **Official docs**: https://svelte.dev/docs
> This page is the project's opinion; the docs are the API. When they differ, the docs win: say so.

## Machine-readable docs

None in the package. `https://svelte.dev/llms.txt` lists the files; `llms-small.txt` fits a session. `docs/svelte/llms.txt` and `docs/kit/llms.txt` are whole bodies: search them. Adding `.md` to a page gives 404.

## What moved in 5

`$state`, `$derived`, `$effect`, `$props` replace `let`, `$:` and `export let`; snippets replace slots; `onclick` replaces `on:click`; `mount()` replaces `new Component()`. Do not mix old and new in one file.

## Rules

- `$derived` for what is computed; `$effect` only for something outside Svelte, and it returns its cleanup.
- `$state` follows changes inside plain objects and arrays, not class instances, `Map` or `Set`: `svelte/reactivity`. `$state.raw` changes only when replaced.
- Taking a field out of a `$state` object loses the link.
- `{#each items as item (item.id)}`: always the key.
- `{@html}` only after a sanitizer.
- **No `$state` or store at module level for user data:** on the server all requests share it. Use `locals`, `load` data or context.

## Data

- `+page.server.ts` for secrets and the database; `+page.ts` runs in the browser too. Secrets come from `$env/static/private`; server code lives in `$lib/server`: a browser import then fails the build.
- What `load` returns is sent to the browser: only the fields shown.
- A check in `+layout.server.ts` does not cover a page whose own `load` runs beside it: check in `hooks.server.ts` or in each `load` and each action.
- Await what the page needs; return the promise for the rest and draw it with `{#await}`. Handle its failure.
- `fetch` from `load`'s own argument: it carries cookies and is not repeated in the browser.
- Writes by form actions with `use:enhance`; `fail(400, …)` for field errors; `invalidate` after.
- `error(404, …)` for a missing record.

## Speed and search

`data-sveltekit-preload-data="hover"` on `<body>`. `enhanced:img`, the largest one with `fetchpriority="high"`. `export const prerender = true` for fixed pages. Head in `<svelte:head>` from `load` data. Fonts from `@fontsource/*`.
