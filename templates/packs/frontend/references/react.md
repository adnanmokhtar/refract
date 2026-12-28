# React reference (19)

> React 19 (19.3.1 on npm, 2026-12-28), with Vite, Next or React Router. Docs: https://react.dev/; they win over this page: say so.

**Machine-readable docs:** none in the package. Index: `https://react.dev/llms.txt`. A page: add `.md` to its address (MDX source). They follow the latest version: compare with `package.json`.

## What moved

- 19: `use()` for a promise or context, `useActionState`, `useFormStatus`, `useOptimistic`, `ref` as a prop, `<Context>` as provider, `<title>` and `<meta>` lifted to the head.
- 19.2: `useEffectEvent` for a value an effect reads without restarting; `<Activity>`.
- React Compiler 1.0: is it on (`reactCompiler`, or the Babel plugin)? On: a hand-written `useMemo` or `useCallback` needs a reason. Off: add one only when the profiler shows waste.

## Rules

- Changing the key on purpose resets a form for a new record.
- `use(promise)`: the promise comes from the server or a cache, never made while drawing.
- `React.lazy` always has `<Suspense>` above it and an error boundary above that.
- Server data in the query layer; shared screen state in the project's one store; view state (filter, tab, page) in the address.
- Filtering a long list while typing: keep the input urgent, give the list `useDeferredValue`, and **memoize the list**, or the deferral does nothing.
- Own server: `renderToPipeableStream` or `renderToReadableStream`, not `renderToString`.
- A plain SPA sends an empty page: a page that must be found needs server drawing or a prerender step.
- `act` is asynchronous in tests.
