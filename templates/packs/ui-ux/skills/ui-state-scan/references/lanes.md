# Lanes of ui-state-scan

Open only the heading of the stack you found. Read names and versions from the lockfile, not from memory.

## React + TanStack Query 5 / SWR / Apollo / RTK Query / hand-rolled `useEffect` + fetch

- Reads data with: `useQuery`, `useSuspenseQuery`, `useInfiniteQuery`, `useQueries`, `useSWR`, `use…Query`, `useEffect` + `fetch`/`axios`/`ky`
- Must reach: `isPending`, `isError`, `isPaused`, `data.length`, `error.status`; `isRefetchError` for §12
- Boundary: RR 7/8 `errorElement`/`ErrorBoundary`; Next `error.tsx`, `not-found.tsx`, `global-error.tsx`; `react-error-boundary`
- Lint: `react-hooks/error-boundaries` (eslint-plugin-react-hooks 7.1.1) flags try/catch around JSX
- Force a state with: MSW 3 + Vitest/RTL; Storybook + msw-storybook-addon 3.0.3; Playwright `page.route`

## Vue 3 / Nuxt 4

- Reads data with: `useFetch`, `useAsyncData`, `useLazyFetch`, TanStack Vue Query
- Must reach: `pending`/`status`, `error`, `v-else`
- Boundary: `error.vue`, `<NuxtErrorBoundary>`, `onErrorCaptured`
- Force a state with: MSW + Vitest/Vue Test Utils; Playwright

## Svelte 5 / SvelteKit

- Reads data with: `load` in `+page(.server).ts`, `createQuery`, `{#await}`
- Must reach: `{:catch}`, `{:else}` on `{#each}`
- Boundary: `+error.svelte`
- Lint: `svelte/require-each-key` (state rows keep identity)
- Force a state with: MSW + Vitest; Playwright

## Angular 20–22

- Reads data with: `httpResource`, `rxResource`, `injectQuery`, `async` pipe
- Must reach: `.isLoading()`, `.error()`, `@if`, `@empty` on `@for`
- Boundary: `withNavigationErrorHandler`, a global `ErrorHandler`
- Lint: `@angular-eslint/template/prefer-at-empty` (22.5.0)
- Force a state with: MSW or `HttpTestingController` per state; Playwright

## Solid / Qwik / plain HTML

- Reads data with: `createResource`, `routeLoader$`, `fetch`
- Must reach: `.loading`, `.error`
- Force a state with: Playwright

## React Native / Expo

- Reads data with: the React lane's libraries + `@react-native-community/netinfo`
- Must reach: the React lane + offline
- Boundary: the navigator's error screen
- Force a state with: RNTL with the API client mocked per state

## Flutter

- Reads data with: `FutureBuilder`, `StreamBuilder`, Riverpod `AsyncValue`, `BlocBuilder`
- Must reach: `ConnectionState.waiting`, `hasError`, `.when(loading:, error:)`
- Force a state with: widget test with a fake repository per state

## Jetpack Compose

- Reads data with: `collectAsStateWithLifecycle` over a sealed `UiState`
- Must reach: exhaustive `when` over Loading / Empty / Error
- Force a state with: Compose UI test fed a fake `StateFlow` per state

## SwiftUI / UIKit

- Reads data with: `.task {}` + an enum state, `AsyncImage` phases
- Must reach: `switch` covering `.loading`, `.empty`, `.failure`
- Force a state with: XCTest per enum case

## Traps by library

- **TanStack Query 5.** Retries a failed query 3 times by default, so a 403 spins for seconds before the error. Offline with the default `networkMode`, a query or mutation is *paused*, not failed: read `isPaused`. `isFetching` is true on every background refetch. `keepPreviousData` is now `placeholderData: keepPreviousData`.
- **react-hook-form.** `isSubmitting` lasts only while the submit callback's promise is pending: an un-awaited `mutate()` ends it at once. `mode: 'onChange' | 'all'` validates on the first keystroke; `onTouched` waits for the first blur.
- **Next.js.** `error.tsx` wraps its segment's page, not its layout; the root layout needs `global-error.tsx`. For a leave guard, read the docs of the installed version.
- **Leave guards.** React Router `useBlocker`; Vue Router `onBeforeRouteLeave`; SvelteKit `beforeNavigate`; Angular `CanDeactivateFn`; `beforeunload` for a closed tab.
- **Not found.** Next `notFound()`; React Router `throw data(null, { status: 404 })` with `isRouteErrorResponse`; SvelteKit `error(404)`; Nuxt `createError({ statusCode: 404 })`.
- **Reverts by itself.** UI drawn from `variables` while pending, React 19 `useOptimistic`, Apollo `optimisticResponse`, SWR `optimisticData` with the default `rollbackOnError`.
- **Empty branch.** `@empty` (Angular), `{:else}` (Svelte), `v-else` (Vue), or an `empty…=` prop handed to a shared table.
