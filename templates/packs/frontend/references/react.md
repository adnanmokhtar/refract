# React reference (19)

> **Framework**: React 19, TypeScript 5 or later, with Vite, Next or React Router.
> **Official docs**: https://react.dev/
> This page is the project's opinion; the docs are the API. When they differ, the docs win: say so.

## Machine-readable docs

None in the package. Index: `https://react.dev/llms.txt`. A page: add `.md` to its address (MDX source). No single full file. They follow the latest version: compare with `package.json`.

## What moved

- 19: `use()` for a promise or context, `useActionState`, `useFormStatus`, `useOptimistic`, `ref` as a prop, `<Context>` as provider, `<title>` and `<meta>` lifted to the head.
- 19.2: `useEffectEvent` for a value an effect reads without restarting; `<Activity>`.
- React Compiler 1.0: is it on (`reactCompiler`, or the Babel plugin)? On: a hand-written `useMemo` or `useCallback` needs a reason, and breaking the rules of hooks costs more. Off: add one only when the profiler shows waste.

## Rules

- What can be computed while drawing is not in state and not in an effect. An effect is for something outside React, and it cleans up.
- A key is the record's id. Changing the key on purpose resets a form for a new record.
- `use(promise)`: the promise comes from the server or a cache, never made while drawing.
- `React.lazy` always has `<Suspense>` above it and an error boundary above that.
- Server data in the query layer; shared screen state in the project's one store; view state (filter, tab, page) in the address.
- Filtering a long list while typing: keep the input urgent, put the list in `startTransition` or `useDeferredValue`.
- Own server: `renderToPipeableStream` or `renderToReadableStream`, not `renderToString`.
- `dangerouslySetInnerHTML` only after a sanitizer.

```tsx
const [query, setQuery] = useState('');
const slowQuery = useDeferredValue(query);
<input value={query} onChange={(e) => setQuery(e.target.value)} />
<Results query={slowQuery} />  {/* memoized: draws after the keystroke */}
```

## Search and fonts

A plain SPA sends an empty page: a page that must be found needs server drawing or a prerender step. Fonts from `@fontsource/*`, never a remote stylesheet.

## Tests

Testing Library: by role and name, what the user does and sees. `act` is asynchronous.
