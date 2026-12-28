# Vue 3 + Pinia reference

> Vue 3.4 or later (3.5.48 on npm, 2026-12-28), Pinia (read the installed major: 2, 3 or 4). Docs: https://vuejs.org/guide/ and https://pinia.vuejs.org/; they win over this page: say so.

**Machine-readable docs:** none in the package. Index: `https://vuejs.org/llms.txt`. A page: add `.md` to its address. `llms-full.txt` is large: search it, do not read it.

**What moved.** 3.3 generic components; 3.4 `defineModel()`; 3.5 `useTemplateRef()`, `useId()`, `onWatcherCleanup()`, and props taken out of `defineProps` stay reactive. **Before 3.5 they do not:** use `toRefs` or `() => props.x`.

## Rules

- `<script setup lang="ts">`, no Options API beside it.
- `watch(() => props.id, …)`, not `watch(props.id, …)`: a plain value never changes.
- Taking fields out of a `reactive` object or a store loses the link: `toRefs`, `storeToRefs`.
- A change to a `shallowRef`'s inside is not seen: replace the value, or `triggerRef`.
- Under `<KeepAlive>` a return runs `onActivated`, not `onMounted`: refetch there.
- Composables do nothing at import, and are called in `setup` before any `await`.
- Pinia: the repo's style, state changed only by actions; server data belongs to the query layer.
- `v-for` never with `v-if` on the same element.

## Speed and search

- `<router-link>` does **not** prefetch the page's chunk, unlike Nuxt and Next. Call the import on hover.
- `defineAsyncComponent({ loader, loadingComponent, errorComponent, delay, timeout })`: without the two components nothing shows while waiting or after a failure.
- `<Suspense>` is still experimental.
- No image component: size, `srcset`, and `fetchpriority="high"` on the largest image by hand.
- An SPA sends an empty page: use Nuxt or a prerender step. Head by `@unhead/vue`.
