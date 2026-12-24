# Angular reference (17 to 22)

> **Framework**: Angular 17 to 22 (`@angular/core` 22.2.1 on npm, read 2026-10-05), RxJS 7.8.
> **Official docs**: https://angular.dev/
> This page is the project's opinion; the docs are the API. When they differ, the docs win: say so. The changes of 20 to 22 were not checked one by one: look up each call in the installed major.

## Machine-readable docs

None in the package. Index: `https://angular.dev/llms.txt`. Short guides: `/assets/context/best-practices.md` and `/assets/context/guidelines.md`. Full: `/assets/context/llms-full.txt`, to search. Adding `.md` to a page answers 200 with the app's empty shell, not the page.

## What moved

17: `@if`, `@for`, `@switch`, `@defer`. 18: running without Zone.js (preview). 19: standalone is the default, so `standalone: true` is not written; incremental hydration. Guards are functions.

## Rules

- Standalone, `OnPush`, `inject()`. Follow the repo where it differs.
- `signal`, `computed`, `effect`. An effect does not copy one signal into another: use `computed` or `linkedSignal`.
- A signal's object is replaced, not changed inside. With `OnPush` an input's object too.
- `@for (item of items(); track item.id)`: the id, not `$index`.
- Every `subscribe` ends: `takeUntilDestroyed()`, `async` or `toSignal()`.
- `switchMap` for reads that follow an input, `exhaustMap` for a submit, `concatMap` for ordered writes. A `subscribe` inside a `subscribe` races.
- `HttpClient` in a feature service. Interceptors for the token, errors and the trace id. `httpResource` reads only.
- `catchError` inside the inner stream: outside, the first error ends the stream.
- Typed reactive forms.
- `bypassSecurityTrust…` only on a value the server cleaned.
- A guard hides a page; the API protects it.

## Server drawing

`provideClientHydration()`, or the browser throws the server's page away. `withIncrementalHydration()` with `@defer (hydrate on viewport)`. Browser code in `afterNextRender`. Data crosses with `HttpClient`'s transfer cache: leave out answers that belong to one user when the page is cached.

## Speed and search

- `loadComponent` and `loadChildren` for each feature, with a preloading strategy.
- `@defer` with `@placeholder` of the same size, `@loading` and `@error`.
- `NgOptimizedImage`: `ngSrc` with size; `priority` on the largest image only.
- `Title` and `Meta` set in a resolver, on the server: a browser-only app sends an empty page.
- Fonts from `@fontsource/*`, preloaded.

## Tests

The repo's runner, with Testing Library or component harnesses.
