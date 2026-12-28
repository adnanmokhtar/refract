# Angular reference (17 to 22)

> `@angular/core` 22.3.4 on npm, 2026-12-28; RxJS 7.8. The changes of 20 to 22 were not checked one by one: look up each call in the installed major at https://angular.dev/. The docs win over this page: say so.

**Machine-readable docs:** none in the package. Index: `https://angular.dev/llms.txt`. Short guides: `/assets/context/best-practices.md` and `/assets/context/guidelines.md`. Full: `/assets/context/llms-full.txt`, to search. Adding `.md` to a page answers 200 with the app's empty shell, not the page.

**What moved.** 17: `@if`, `@for`, `@switch`, `@defer`. 18: running without Zone.js (preview). 19: standalone is the default, so `standalone: true` is not written; incremental hydration.

## Rules

- Standalone, `OnPush`, `inject()`, typed forms, functional guards. Follow the repo where it differs.
- An effect does not copy one signal into another: use `computed` or `linkedSignal`.
- A signal's object is replaced, not changed inside. With `OnPush` an input's object too.
- `track item.id`, not `$index`.
- Every `subscribe` ends: `takeUntilDestroyed()`, `async` or `toSignal()`.
- `switchMap` for reads that follow an input, `exhaustMap` for a submit, `concatMap` for ordered writes. A `subscribe` inside a `subscribe` races.
- `catchError` inside the inner stream: outside, the first error ends the stream.
- `httpResource` reads only.
- `bypassSecurityTrust…` only on a value the server cleaned.

## Server drawing

`provideClientHydration()`, or the browser throws the server's page away. `withIncrementalHydration()` with `@defer (hydrate on viewport)`. Browser code in `afterNextRender`. `HttpClient`'s transfer cache: leave out answers that belong to one user when the page is cached.

## Speed and search

- `@defer` with `@placeholder` of the same size, `@loading` and `@error`.
- `NgOptimizedImage`: `ngSrc` with size; `priority` on the largest image only.
- `Title` and `Meta` set in a resolver, on the server: a browser-only app sends an empty page.
