---
name: ssrf-scan
description: "Checks code that fetches, or sends the browser to, an address a user chooses: SSRF and open redirects in webhooks, link previews, import by URL, next= links. Traces the address and what blocks internal hosts."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ssrf-scan

The server sends a request to an address the user chose, or sends the **browser** there (§7).

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/ssrf-scan.sh <root>`; its groups are numbered apart from the classes: 1 is every outbound call, 2 → §1 · 3 → §4 · 4 → §2, §3 · 5 → §7. Nothing prints for §5 and §6: ask them of each call. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

**Follow the address back.** It is often not in the route: a shared client receives `input.shopDomain`, or a saved `settings.apiUrl` a tenant wrote. A helper that fetches its own parameter is the client; every caller (2c) is the sink. An address a model chose is outside input (`completion-sources.txt`, when `llm-trust-scan` ran).

## Classes (the number is the §)

CWE-918 (§1 to §6), CWE-601 (§7). High; critical when metadata or an internal service answers.

1. **User-controlled URL with no allow-list**, or a host placed into `https://${slug}.vendor.com`.
2. **Internal ranges not blocked:** the check reads the name, not the **resolved address**. A one-word host (`redis`, `db`) resolves inside.
3. **Name checked, address not pinned** (DNS rebinding): resolve once, check that address, connect to it (`undici` `connect` or `lookup`, Go `DialContext`, a custom adapter in `requests`). A file in 4a and not in 4b has this shape.
4. **Redirects followed** by a client that does so by default, each hop unchecked. No hit in group 3 on such a client **is** the finding.
5. **Schemes** other than `https:` accepted.
6. **Metadata reachable:** IMDSv1 still served (`http_tokens = "optional"`), nothing blocks the address. A network policy never covers the pod's own loopback, and an "everything except private" rule often lets the database range back in ([`finding-verification.md`](../../../../snippets/finding-verification.md) § 4 NET1, NET2).
7. **User-controlled redirect target:** `?next=`, a `Location` header, `<meta http-equiv="refresh">`, `window.open`. It passes login codes to a stranger. Safe: a relative path (refuse a scheme, `//` and `/\`), else origins compared after parsing: `startsWith('https://our.app')` accepts `https://our.app.evil.example`.

A deny-list is **not** a fix: it misses `[::ffff:169.254.169.254]`, number forms and rebinding. Also flag an image or document parser that fetches (SVG, ImageMagick, HTML to PDF).

## Output

```
ssrf-scan — <scope>
1. src/services/preview.service.ts:31   [report-with-fix]  critical
   §1 — fetch(req.body.url), no allow-list; source: POST /preview body.url; reaches 169.254.169.254.
   Fix: host allow-list, pinned public address, https only, redirect: 'error'.
Class coverage: §1 checked (12 hits → 1) · … all seven
```

Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
