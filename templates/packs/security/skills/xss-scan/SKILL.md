---
name: xss-scan
description: "Use when asked to check a web page or frontend for XSS, CSRF or what the browser can leak: raw HTML, markdown, javascript: links, postMessage, CSP, framing, cookies, tokens in storage, secrets in the bundle."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: xss-scan

The fault: an attacker acts through the victim's browser, or reads what the app left or shipped there.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/xss-scan.sh <root>`; group **N** feeds class **§N**, and `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Open the file of each stack found. Client: [`react`](references/react.md), [`vue`](references/vue.md), [`angular`](references/angular.md), [`svelte`](references/svelte.md). Server: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md). It names the raw hatches, the sanitiser, and the CSP, CSRF and cookie controls with their defaults.
3. For each hit read the component or handler and trace the value: prop, parent, fetch, then the field **another user writes**. More than 50 hits: rank by file, and close a file that never reaches a browser with one read.

**Taint:** request values, API fields a user wrote, imported and partner data, model output (`completion-sources.txt`), the URL, `referrer`, `window.name`, message data, web storage. A developer's constant is not; a text editable in a CMS is.

## Classes

### 1. Raw-HTML sink
A05 · CWE-79 · critical when stored, high from the URL, medium when only a trusted admin writes it. `dangerouslySetInnerHTML`, `v-html`, `{@html}`, `innerHTML`, `document.write`, `srcdoc`, `bypassSecurityTrust*` over a tainted value with no sanitiser at the sink. Fix: render text; else sanitise as the last step, nothing changed after. A same-origin popup or frame is the app.

### 2. Markdown with HTML on
CWE-79 · as §1. The renderer passes HTML (`marked`, `showdown`, `rehype-raw`, `html: true`) and no sanitiser follows it. User-written MDX is code execution. A shared wrapper counts only when every call uses it.

### 3. URL-scheme sink
CWE-79 · high; critical when stored. `href`, `action`, `location =`, `window.open` from data: `javascript:` survives escaping. Fix: allow `https`, `http`, `mailto` after `new URL`. The redirect half is `ssrf-scan` §7; one finding per sink.

### 4. DOM-based XSS
CWE-79/95 · high. Hash, query, referrer or storage into `innerHTML`, `eval`, a string timer, `$(…)`. The server never sees it.

### 5. postMessage
CWE-346/201 · high when it reaches a sink, changes state or sends a token; else low. No exact `e.origin` check first (`includes`, `endsWith`, a loose regex fail), or `'*'` with private data. Workers and sockets are not this.

### 6. Server-rendered XSS
CWE-79 · critical or high stored, high reflected. A raw template hatch, HTML built as a string (read every builder 6c reaches), `JSON.stringify` inside `<script>` with `<` not escaped, and **documents built in the browser** for print, labels or popups (6h): every `${}` is escaped or provably a number. User text as the template itself is `injection-scan` §7.

### 7. Content-Security-Policy
A02 · CWE-693 · medium; high beside a §1–§6 finding; low for `style-src` only. Missing, report-only or off; `'unsafe-inline'` with no nonce, `'unsafe-eval'`, `*`, `https:`; no `object-src 'none'` or `base-uri`. `'unsafe-inline'` beside a nonce and `'strict-dynamic'` is fine. The usual miss: headers on the API while the proxy serves `index.html` bare; an nginx `add_header` in a `location` drops the parent's. Code alone leaves it UNVERIFIED when a deployed URL exists.

### 8. Clickjacking
CWE-1021 · medium with one-click actions, else low. Neither `frame-ancestors` nor `X-Frame-Options`. `ALLOW-FROM` and a `<meta>` policy do nothing.

### 9. CSRF
A01 · CWE-352 · critical when it reaches takeover, high on money, roles or accounts, else medium. First ask if a cookie carries auth: bearer only → N/A. The surface is the routes that read the cookie, within its `Path`. Protection off, no control at all, a GET that changes something, a POST form with no token. `SameSite` is depth, not the fix.

### 10. Tokens in web storage
A07 · CWE-922 · high for long-lived, medium for short. Hardening on its own; a finding when chained to a script finding on the origin, at that severity. A script-written cookie is the same.

### 11. Cookie flags
CWE-614/1004/1275 · high without `HttpOnly` or `Secure` on a session cookie, medium for `SameSite`, low otherwise. Read the framework's session config and any options helper. `secure: false` outside production is fine once the production branch is shown.

### 12. Secrets in the client bundle
A04 · CWE-798/200 · critical for a server credential; low for internal hosts. A public prefix on a secret, build config that inlines private env (one value, or the whole environment), a widened public prefix, private values in the first page's data, a server module in client code, a secret prefix in the output (12d is the proof). Public by design: Stripe `pk_`, Firebase web key, Supabase `anon`, Sentry DSN, analytics write keys. Rotate first.

### 13. Production source maps
CWE-540 · low; medium when they show §12. Hidden maps the deploy deletes are fine.

### 14. Third-party scripts
A08 · CWE-353/829 · medium on login and payment pages, else low. No integrity attribute on a fixed URL. **Runtime injectors** (tag manager, pixel, "custom head code") mounted on login, signed-in or admin routes: medium; high when someone outside the platform team can edit them. Find who writes the value and which layout mounts it.

### 15. `noopener`
CWE-1022 · low; medium for `window.open` of a user's URL. Browsers cover anchors, not `window.open`.

### 16. Client-only authorization
A01 · CWE-602 · takes the server finding's severity. A guard, `<Can>` or hidden button whose API route does not enforce the same permission; cite both ends. When the server publishes a route-permission manifest, check it is complete, then sample the destructive gates. API in another repository: `blocked`, with the call that would prove it.

## Not a finding

An escaped binding. `innerHTML = ''`, `textContent`. A sink whose server sanitiser is cited. A risk the project's decision log accepts, for the part its reason covers. Never propose a deny-list or a hand-made escape.

## Output

```
xss-scan — lanes: React/Next · Express + EJS
1. src/components/Comment.tsx:10   critical  [report-with-fix]
   §1 — __html: comment.body, another user's text (GET /api/comments), no sanitiser. A05:2025 · CWE-79
   Fix: render {comment.body}, or DOMPurify.sanitize at this line.
Class coverage: §1 checked (9 hits → 1) · §5 N/A (no listener) · … all sixteen
```

Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`; no build output blocks 12d and 13b. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
