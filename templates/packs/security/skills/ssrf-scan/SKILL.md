---
name: ssrf-scan
description: Use when asked about SSRF or open redirects, or to check code that fetches or redirects to an address a user chooses (webhook, link preview, import by URL, next= link). Traces the address and what blocks internal hosts.
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ssrf-scan

The fault: the server sends a request to an address the user chose, so it reaches cloud metadata, internal services or its own admin ports. Same taint, other sink: the server sends the **browser** to an address the user chose (§7).

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/ssrf-scan.sh <root>`; its groups are numbered apart from the classes: 1 is every outbound call, 2 → §1 · 3 → §4 · 4 → §2, §3 · 5 → §7. Nothing prints for §5 and §6: ask them of each call by hand. `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. **Follow the address back.** It is often not in the route: a shared client receives `request.url`, `input.shopDomain`, or a saved `settings.apiUrl` a tenant wrote. A helper that fetches its own parameter is the client; every caller (2c) is the sink. Rules inside it cover only callers that cannot go around it.
3. Look first at: webhook and callback registration, image or avatar by URL, link preview, HTML to PDF or image, import from URL, any proxy route.
4. When `llm-trust-scan` ran, its `completion-sources.txt` lists model output: an address the model chose is outside input.

## Classes

A01:2025 · CWE-918 (§1 to §6), CWE-601 (§7). High; critical when metadata or an internal service answers.

### 1. User-controlled URL with no allow-list
`fetch(req.body.url)`, or a host placed into `https://${slug}.vendor.com`. Safe: an allow-list of hosts, `https:` only, checked before the call.

### 2. Internal ranges not blocked
The check reads the name and not the **resolved address**. Block `169.254.0.0/16`, `127.0.0.0/8`, `::1`, `10/8`, `172.16/12`, `192.168/16`, `0.0.0.0`, their IPv6 forms, and `metadata.google.internal`. A one-word host (`redis`, `db`) also resolves inside.

### 3. Name checked, address not pinned (DNS rebinding)
The name is checked, then resolved again by the client. Resolve once, check that address, and connect to it. A file in 4a and not in 4b has this shape.

### 4. Redirects followed to a denied host
A client that follows redirects by default, with no check of each hop. Turn it off, or check every hop. No hit in group 3 on such a client **is** the finding.

### 5. Dangerous schemes
`file:`, `gopher:`, `dict:`, `ftp:`, `data:` accepted.

### 6. Metadata reachable
The instance still serves IMDSv1 (`http_tokens = "optional"`), or nothing blocks the metadata address. A network policy lowers severity only by what it really closes: it never covers the pod's own loopback, and an "everything except private" rule often lets the database range back in. Rate what is left ([`finding-verification.md`](../../../../snippets/finding-verification.md) § 4 NET1, NET2).

### 7. User-controlled redirect target (open redirector)
`?next=`, `?returnUrl=`, `?continue=` in a redirect call, a `Location` header, a `<meta http-equiv="refresh">` built in a string, `location.assign`, `window.open`, or a URL built from a host parameter. It passes login codes and tokens to a stranger. Safe: a relative path only (refuse a scheme, `//` and `/\`), else an allow-list of origins compared after parsing. `startsWith('https://our.app')` accepts `https://our.app.evil.example`. On a login path, also hand it to `@auth-reviewer`.

## Fix shape

```ts
const u = new URL(input);
if (u.protocol !== 'https:' || !ALLOWED_HOSTS.has(u.hostname)) throw new BadRequest();
const ip = await resolvePublic(u.hostname);            // refuses private and metadata ranges
await fetch(u, { redirect: 'error', dispatcher: pinTo(ip) });
```

| Stack | Where to pin and stop redirects |
|---|---|
| Node | `undici` `connect` or `lookup`; `redirect: 'error'`, axios `maxRedirects: 0` |
| Python | `requests` with `allow_redirects=False` and a custom adapter; `httpx` `follow_redirects=False` |
| Go | `http.Transport.DialContext`; `CheckRedirect` |
| Java | a URL check plus `Redirect.NEVER` |
| Ruby, PHP | `Net::HTTP` with a resolved address; Guzzle `allow_redirects => false`; no `file_get_contents` on input |

## Not a finding

A fixed or internal address the user cannot change. A fetch already behind an allow-list. A deny-list is **not** a fix: it misses `[::ffff:169.254.169.254]`, number forms and rebinding.

## Upload egress note

Uploads and downloads → `file-access-scan`. Flag here an image parser that fetches (SVG, ImageMagick, HTML to PDF).

## Output

```
ssrf-scan — <scope>
1. src/services/preview.service.ts:31   [report-with-fix]  critical
   §1 — fetch(req.body.url), no allow-list; source: POST /preview body.url; reaches 169.254.169.254.
   Fix: host allow-list, pinned public address, https only, redirect: 'error'.
Class coverage: §1 checked (12 hits → 1) · … all seven
```

Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
