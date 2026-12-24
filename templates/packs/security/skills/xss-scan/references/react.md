# xss-scan: React and Next.js

- **Raw sinks.** `dangerouslySetInnerHTML`, `srcDoc`, `ref.current.innerHTML`. JSX text and attributes escape.
- **URL attributes.** React 19 blocks `javascript:` in `href`, `src`, `action`, `formAction`; 18 and older only warn: read the lockfile. Never covered: `window.open`, `location`, `data:` in an iframe.
- **Markdown.** `react-markdown` is safe until `rehype-raw`; then `rehype-sanitize` must follow it. `allowDangerousHtml`, `next-mdx-remote` on user text. `DOMPurify.sanitize(marked.parse(x))`, never the reverse.
- **JSON-LD.** `JSON.stringify(x).replace(/</g, '\\u003c')`.
- **CSP.** `headers()` in `next.config.*`; a nonce from `middleware.ts` or `proxy.ts`. No framing header by default.
- **CSRF.** Server Actions compare `Origin` with `Host`; route handlers check nothing.
- **Bundle.** `NEXT_PUBLIC_*`, `REACT_APP_*`, `VITE_*`, `env:` in `next.config.*`, anything a `'use client'` file imports. A Vite app ships all of `src/`. Guard server modules with `import 'server-only'`.
- **Maps.** `productionBrowserSourceMaps: true`; Vite `build.sourcemap: true`; Create React App emits maps unless `GENERATE_SOURCEMAP=false`.
- Solid `innerHTML`, Lit `unsafeHTML`, Alpine `x-html` and jQuery `.html()`, `.append(str)`, `$(str)` are the same sink in other client code.
