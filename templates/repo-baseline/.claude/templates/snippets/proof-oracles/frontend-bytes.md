# Proof oracles: frontend, bytes shipped

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Measure a **production build**, never a dev server, on mobile (Lighthouse default throttling) **and** desktop. For a cost claim read [`timing.md`](timing.md).

## Oracles

- **Bytes per route** (V48, V150): Brotli bytes per route are equal across two builds of one commit; base → head is an exact delta under the budget
- **Lighthouse median** (V48–V51, V147, V149): in [`frontend-load.md`](frontend-load.md)
- **Build-output grep** (V150, V151): a dev-only marker or transpiler helper is absent from the production build output (deterministic, n = 1)

## Bytes per route

Build the same commit twice: the bytes match exactly, or find the non-deterministic input before trusting any delta. Base and head
on one lockfile then give an exact delta with no noise band. Vite (manifest at `.vite/manifest.json` from Vite 5; run in the app's
directory, `dist` is the default `outDir`), the entry closure and then what each lazy route adds:

```bash
npx vite build --manifest >/dev/null && node -e '
const fs=require("fs"),z=require("zlib"),p=require("path"),d=process.argv[1],m=JSON.parse(fs.readFileSync(p.join(d,".vite/manifest.json")));
const br=f=>z.brotliCompressSync(fs.readFileSync(p.join(d,f))).length, kb=n=>(n/1024).toFixed(1).padStart(8)+" KB br";
const walk=(k,s)=>{if(s.has(k))return 0;s.add(k);const c=m[k];return br(c.file)+(c.css||[]).reduce((a,f)=>a+br(f),0)+(c.imports||[]).reduce((a,i)=>a+walk(i,s),0)};
for(const[k,c]of Object.entries(m))if(c.isEntry){const E=new Set;console.log(kb(walk(k,E))+"  entry  "+k);
  for(const[r,rc]of Object.entries(m))if(rc.isDynamicEntry)console.log(kb(walk(r,new Set(E)))+"  +route "+r)}' dist
```

Next.js 16.1+: `npx next experimental-analyze --output` (writes `.next/diagnostics/analyze`); webpack builds: `ANALYZE=true` with
`@next/bundle-analyzer`. Any bundler: `npx size-limit --json` (brotli by default), one entry per route chunk glob. Label the number
`measured (brotli, <tool@version>, <sha>)`; raw or "stat" sizes are not what users download.

## Build-output grep

Build with the project's production command and grep the output (`dist`, `build`, `.next/static`, `.output/public`), never the
source. Present before the fix, absent after.

- Dev code: React's development warning text, `[Vue warn]`, `setupWorker`, `whyDidYouRender`, `react-scan`, `redux-logger`, `@faker-js`, RTK `devTools:!0`, `sourceMappingURL=…map` (and `curl` the map: 200 = served)
- Legacy JS, per chunk: `regeneratorRuntime`, `_classCallCheck`, `core-js/modules/`, `_asyncToGenerator`, `@babel/runtime/helpers`, esbuild's `__publicField(` / `__spreadValues(` / `__async(`

## Class variants

### V48. Bundle bytes per route: bytes per route

- a dynamic import made static by another import of the same module
- a heavy library in a shared layout, or in a `'use client'` file that could render on the server; one vendor chunk from `manualChunks`; a CSS-in-JS runtime
- barrels: a full-package named import, `* as`, a side-effectful internal barrel, icon packs, moment locales, `ns[key]`, re-export chains
- duplicates: semver-major twins, a hoisting failure, CJS and ESM twins, two copies of the UI framework

### V150. Legacy JS and polyfills: build-output grep, bytes per route

- an explicit `build.target` below the bundler default; a browserslist with `ie 11` / `op_mini`; `core-js` entry imports; `polyfill.io` (also a security row); a `tsconfig` target, which matters only when `tsc` emits

### V151. Dev-only code in the build: build-output grep

- the markers above; RTK `devTools` defaults to true; a mock arm chosen by a runtime flag ships both arms
