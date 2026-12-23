# Vue 3 + Pinia reference

> **Framework**: Vue 3.4 or later (`vue` 3.5.43 on npm, read 2026-10-05), Pinia (read the installed major: 2, 3 or 4), Vite, TypeScript 5 or later.
> **Official docs**: https://vuejs.org/guide/ and https://pinia.vuejs.org/
> This page is the project's opinion; the docs are the API. When they differ, the docs win: say so.

## Machine-readable docs

None in the package. Index: `https://vuejs.org/llms.txt`. A page: add `.md` to its address. `llms-full.txt` is large: search it, do not read it.

## What moved

3.3 generic components; 3.4 `defineModel()`; 3.5 `useTemplateRef()`, `useId()`, `onWatcherCleanup()`, and props taken out of `defineProps` stay reactive. **Before 3.5 they do not:** use `toRefs` or `() => props.x`.

## Rules

- `<script setup lang="ts">`, typed `defineProps<Props>()` and `defineEmits`. No Options API beside it.
- `watch(() => props.id, …)`, not `watch(props.id, …)`: a plain value never changes.
- Taking fields out of a `reactive` object or a store loses the link: `toRefs`, `storeToRefs`.
- A change to a `shallowRef`'s inside is not seen: replace the value, or `triggerRef`.
- A `computed` changes nothing.
- A listener, timer or socket opened in `onMounted` closes in `onUnmounted`. Under `<KeepAlive>` a return runs `onActivated`, not `onMounted`: refetch there.
- Composables: `useThing()`, return an object, do nothing at import, and are called in `setup` before any `await`.
- Pinia: the repo's style (setup or options), state changed only by actions; server data belongs to the query layer.
- `v-html` only after a sanitizer. `v-for` with `:key` as the record's id, never with `v-if` on the same element.
- No `fetch` in a component: the project's API service.

## Speed

- `<router-link>` does **not** prefetch the page's chunk, unlike Nuxt and Next. Call the import on hover.
- `defineAsyncComponent({ loader, loadingComponent, errorComponent, delay, timeout })`: without the two components nothing shows while waiting or after a failure.
- `<Suspense>` is still experimental.
- No image component: size, `srcset`, and `fetchpriority="high"` on the largest image by hand.

## Search and fonts

An SPA sends an empty page: use Nuxt or a prerender step. Head by `@unhead/vue`. Fonts from `@fontsource/*`.

## Tests

Vitest with Vue Test Utils or Testing Library: act and check, no snapshot of the whole tree.
