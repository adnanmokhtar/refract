---
name: xss-scan
description: "Checks a web page or front end for XSS, CSRF and what the browser can leak: raw HTML, markdown, javascript: links, postMessage, CSP, framing, cookies, tokens in storage, secrets in the bundle. Not for SQL or shell (injection-scan)."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: xss-scan

An attacker acts through the victim's browser, or reads what the app left or shipped there.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/xss-scan.sh <root>`; group **N** feeds class **§N**. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- Open the file of each stack found. Client: [`react`](references/react.md), [`vue`](references/vue.md), [`angular`](references/angular.md), [`svelte`](references/svelte.md). Server: [`node`](references/node.md), [`python`](references/python.md), [`jvm`](references/jvm.md), [`php`](references/php.md), Go and Rails [`other-servers`](references/other-servers.md).
- Trace each value to the field **another user writes**; model output, imported data, the URL, `window.name` and web storage count too. A developer's constant does not; a text editable in a CMS does.

## Classes (the number is the §)

1. **Raw-HTML sink:** critical when stored, medium when only a trusted admin writes it. Render text, else sanitise as the **last** step.
2. **Markdown with HTML on** and no sanitiser after it. User-written MDX is code execution.
3. **URL-scheme sink:** `javascript:` survives escaping. Allow `https`, `http`, `mailto` after `new URL`. The redirect half is `ssrf-scan` §7; one finding per sink.
4. **DOM-based XSS.** The server never sees it.
5. **postMessage** with no exact `e.origin` check first (`includes`, `endsWith`, a loose regex fail), or `'*'` with private data.
6. **Server-rendered XSS:** also `JSON.stringify` inside `<script>` with `<` not escaped, and **documents built in the browser** for print, labels or popups (6h): every `${}` is escaped or provably a number.
7. **Content-Security-Policy:** `'unsafe-inline'` beside a nonce and `'strict-dynamic'` is fine. The usual miss: headers on the API while the proxy serves `index.html` bare; an nginx `add_header` in a `location` drops the parent's. Code alone leaves it UNVERIFIED when a deployed URL exists.
8. **Clickjacking.** `ALLOW-FROM` and a `<meta>` policy do nothing.
9. **CSRF:** first ask if a cookie carries auth: bearer only → N/A. The surface is the routes that read the cookie, within its `Path`, and any GET that changes something. `SameSite` is depth, not the fix.
10. **Tokens in web storage:** Hardening on its own; chained to a script finding on the origin, at that severity. A script-written cookie is the same.
11. **Cookie flags.** `secure: false` outside production is fine once the production branch is shown.
12. **Secrets in the client bundle:** a public prefix on a secret, build config that inlines private env (one value, or the whole environment), a widened public prefix, private values in the first page's data, a server module in client code; 12d is the proof. Public by design: Stripe `pk_`, Firebase web key, Supabase `anon`, Sentry DSN, analytics write keys. Rotate first.
13. **Production source maps:** hidden maps the deploy deletes are fine.
14. **Third-party scripts:** **runtime injectors** (tag manager, pixel, "custom head code") on login, signed-in or admin routes; high when someone outside the platform team can edit them.
15. **`noopener`:** browsers cover anchors, not `window.open`.
16. **Client-only authorization:** a hidden button whose API route does not enforce the same permission; cite both ends, at the server finding's severity. API in another repository: `blocked`, with the call that would prove it.

Not a finding: a sink whose server sanitiser is cited; a risk the project's decision log accepts, for the part its reason covers. Never propose a deny-list or a hand-made escape.

## Output

```
xss-scan — lanes: React/Next · Express + EJS
1. src/components/Comment.tsx:10   critical  [report-with-fix]
   §1 — __html: comment.body, another user's text (GET /api/comments), no sanitiser. A05:2025 · CWE-79
   Fix: render {comment.body}, or DOMPurify.sanitize at this line.
Class coverage: §1 checked (9 hits → 1) · §5 N/A (no listener) · … all sixteen
```

No build output blocks 12d and 13b. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
