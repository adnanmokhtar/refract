---
name: data-exposure-scan
description: "Use when asked whether an app leaks data: error text, stack traces, debug or metrics pages, responses with too many fields, account enumeration, secrets or personal data in logs, cached private pages, timing-unsafe compares."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: data-exposure-scan

The fault: the running app hands out what it should keep, in a response, a log, a trace, a URL or a served file.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/data-exposure-scan.sh <root>`; group **N** feeds class **§N**, and `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Open the file of each stack found: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md). It names the error handler, debug switch, redaction and constant-time compare.
3. For each hit read the function, its middleware and the config **production** loads. A debug flag that defaults to on is on wherever nobody set it. A dev-only file is no finding unless production loads it. Set `MODELS='user|<name>'` and run again when 4b names other models.
4. Some leaks have no line to find: a framework's default handler, default docs page, default header. The missing override is the finding.

## Classes

Severity follows what leaks. A stack trace with a connection string is high; one with a path is low.

### 1. Raw exception content in a response
A10 · CWE-209 · medium; high when it can carry secrets or bound values. Read every handler in 1a: does any field of the exception reach the body? Follow each 1b value. **Stored, then served:** a catch that copies raw text into a job's `lastError` or a result row other members see (1c). **Stored is enough:** driver and HTTP errors carry bound values, addresses and bodies, so raw text kept in a row is a finding (CWE-532) even when nothing serves it. Fix: log the detail with a request id; answer and store a fixed code. A typed 4xx message is by design.

### 2. Debug mode in production
A02 · CWE-489 · critical for an interactive console, high for a debug page, medium for a stack on request. On, or on when unset.

### 3. Debug, admin, metrics and docs surfaces
CWE-200/306 · critical for heap dump, environment or an open admin panel; high for profilers; medium for detailed health or internal docs; low for a public API's spec. For each: which listener, which guard, which switch turns it off in production. A route that returns the process environment or config counts.

### 4. Over-returning responses
A01 · API3 · CWE-213 · high for credentials, tokens or others' personal data (critical without login), medium for internal fields. The handler returns the entity, the row or `SELECT *`. A 4b field on a model with no 4c line that some handler sends whole. An ORM `include` adds every scalar. A select list in the query is a projection. Follow every 4d read to its response.

### 5. Account and resource enumeration
A07 · CWE-204/208 · medium on login, reset and signup; low for 403 against 404. A different message, status or **time**: the unknown-user branch returns before the password hash runs. Also: a field check after the lookup gives 422 against 409; one identity table behind every workspace's form. Per-IP limits are only as good as 5d. Fix: one answer, a dummy hash.

### 6. Secrets and personal data in logs
A09 · CWE-532 · high for credentials, cookies, tokens, signed-link signatures, card data; medium for personal data. A log call takes a secret, a whole request or user object, or personal fields. A masked value is fine.
- **Redaction present is not complete:** every header and query name in 6d and 7b that the redact list lacks is a candidate. Compare two redactors with each other.
- **Outside the request log:** a body turned into text in the message (6e) escapes redaction; traces carry errors and URLs (6f); the proxy logs the full URL and headers before the app runs (6g).
- **Model calls (6i):** a prompt, retrieved text or completion in a log is the finding; counts and ids are not.
A hash of an email or an id is not redaction.

### 7. Credentials in URLs
A07 · CWE-598 · medium for long-lived, low for single-use. Token, key, password or session id in a query or path. Then follow the address: a request log, a failed outbound call or a trace that writes it whole is a §6 finding of its own, as redaction by field name does not see inside it. OAuth `code` and `state` belong there.

### 8. Fingerprinting headers
CWE-497 · low, once per app. `X-Powered-By`, versioned `Server`, `X-Runtime`.

### 9. Private responses cacheable
CWE-524/525 · high when a shared cache can serve one user to another, else low to medium. `public` or `s-maxage` behind login, no `no-store` on private JSON, a page or cache key without the user in it, an ETag on a secret.

### 10. Internal files served
CWE-538/527/530 · critical for `.git`, `.env`, dumps, keys; high for source; medium for maps; low for `.DS_Store`. Files committed under a served folder, a mount on the project root, a deploy that copies the checkout.

### 11. GraphQL schema disclosure
CWE-200 · low; medium when it shows admin mutations. Introspection, a playground or field suggestions on in production.

### 12. Error codes that disclose decision state
CWE-209/204 · medium for a forwarded upstream body or an auth step; low for a constraint name. `err.name` of a token check, `err.response.data` sent on.

### 13. Timing-unsafe secret comparison
CWE-208 · medium; high on a webhook signature or admin key. A signature, key, code or token compared with `===`, `==`, `.equals`. A repository often does it right in one place and wrong in another. A plaintext token looked up in the database: store its hash.

## Not here

Committed secrets → `secret-scan-method`. Forged log lines → `injection-scan` §10. Bundle maps and keys → `xss-scan`. Uploads → `file-access-scan`. Proxy banners → `iac-scan`. Personal-data law → `@data-privacy-reviewer`. Mass assignment → `@api-security-reviewer`.

## Output

```
data-exposure-scan — roots: api, web
1. src/app.js:46   [report-with-fix]  high · A10 · CWE-209
   §1 — the global handler returns err.message and err.stack to every caller; a failed query shows its SQL.
   Fix: log with the request id; answer { error: "internal_error", requestId }.
Class coverage: §1 checked (6 hits → 1) · §11 N/A (no GraphQL) · … all thirteen
```

Say what leaks and to whom. `[report-flagged]` names the runtime fact still to confirm. §6 names each sink read; one not read makes it `blocked`. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
