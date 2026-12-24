---
name: injection-scan
description: "Use when asked to check code for injection: SQL, NoSQL, shell commands, eval, templates, XML, LDAP, deserialization, prototype pollution, ReDoS, CSV formulas. Traces user input to each interpreter and says what makes it safe."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: injection-scan

The fault: a value an attacker controls reaches an interpreter and is read as code instead of data.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/injection-scan.sh <root>`; group **N** feeds class **§N**, and `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Open one stack file per stack in the manifests: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md). It holds the raw escape hatches, their safe twins and the fix's API.
3. For each hit read the whole function, then walk back to a source or a constant. Start also from the entry points in group 16. Read every file in 4d whole: `const run = promisify(exec)` hides the call.
4. `scripts/`, `tools/` and `bin/` close as one line only after you checked that no image, job or route runs them. Shipped code is never closed in bulk.

## The taint rule

**Sources:** the whole request (headers, cookies, file names and contents too); queue, webhook and socket payloads (a signature proves the sender, not the content); third-party responses and imported files; model output (`llm-trust-scan` writes `completion-sources.txt`); and **stored values a user once wrote**: trace the column to its writer.

**What ends it:** a bind parameter, an argv array with no shell, a safe loader, a hardened parser, a fixed template with the value as context; a parse to int, UUID, bool, date or enum that rejects failure; a map from input to a server constant.

**What does not:** escaping or quoting helpers, deny-lists, a WAF, client checks, a length or `IsString` check, "we use an ORM". An escaped sink is still reported, one step lower, `[report-flagged]`. LDAP is the exception: its encoder is the fix.

## Classes

Severity assumes an ordinary user reaches the source. Only an administrator can: one step lower.

### 1. SQL injection
A05 · CWE-89 · critical. Query text built from input: concat, format call, or an ORM raw call. A tagged template binds; the same text passed to `query(...)` does not. `execute("… %s", (v,))` binds, `"… %s" % v` splices. Stored procedures: `EXECUTE '…' || col` splices, `format('%I')` and `USING` bind. A dump or seed written as text with doubled quotes is safe only when the file pins `standard_conforming_strings = on`.

### 2. Non-bindable identifiers
CWE-89 · critical. `ORDER BY`, direction, table, column, and often `LIMIT` cannot be bound, so a query with every value bound can still be injectable. Look for object keys used as columns (`Object.keys(body)` in a `SET` list). Fix: an allow-list map to constants; quoting an identifier alone still exposes any column. 2c brings migrations back in scope.

### 3. NoSQL injection
CWE-943 · critical on login or `$where`, else high. A request value reaches a filter with no scalar check, so `{"$ne": null}` matches. SQL ORMs with operator objects have the same hole. Fix: schema-validate to scalars, pin `$eq`.

### 4. OS command injection
CWE-78 · critical. Input in a string a shell parses, `shell: true` with an argv included. Fix: argv array, absolute binary path; then check §5.

### 5. Argument injection
CWE-88 · high; critical when the option runs code. No shell, but a value starting with `-` becomes an option (`--upload-pack=`, `-oProxyCommand=`, `-o file`), or a coder prefix (`msl:`) for ImageMagick. Fix: `--` before the value (git: `--end-of-options`), reject a leading `-`, check the shape. `escapeshellarg` does not help.

### 6. Code and expression-language injection
CWE-94/95/917 · critical. Input or a stored row reaches `eval`, `new Function`, `vm`, dynamic `require`, `getattr`, `send`, `constantize`, SpEL, OGNL. Saved formulas, rules and filters count. A sandbox library or a character filter is not a fix; a handler map or a real grammar is.

### 7. Server-side template injection (SSTI)
CWE-1336 · critical. The user controls the template text or the view name, not a variable in it. `render(view, req.query)` counts. Hand-made `{{var}}` replacement (7c) is low: use one pass with a function replacer.

### 8. XXE
CWE-611/776 · high; critical when it reaches secrets. A parser that resolves DTDs, by default or by flag. Doors: SOAP, SAML, SVG, office files, feeds, XSLT.

### 9. LDAP and XPath injection
CWE-90/643 · high; critical on a login filter. Fix: the library's filter encoder, or an XPath variable.

### 10. Header, email-header and log injection
CWE-113/93/117 · medium. CR/LF in a header (most runtimes reject it: check the version), a contact form adding `Bcc:`, a newline in a plain-text log. A JSON logger already escapes.

### 11. Insecure deserialization
A08 · CWE-502 · critical. A format that rebuilds types: pickle, `yaml.load`, `ObjectInputStream`, `unserialize`, `Marshal`, `BinaryFormatter`, `node-serialize`. The source hides in cookies, caches, queues, model files. A signature is not the fix; another format is.

### 12. Prototype pollution
CWE-1321 · high; critical with a gadget. A recursive merge or path-set of request JSON with no guard on `__proto__`, `constructor`, `prototype`. Read each 12b function for the guard, and the body parser's defaults.

### 13. ReDoS
A10 · CWE-1333 · medium; high on an open hot path. A regex built from input, or a constant one with nested (`(a+)+`) or adjacent overlapping quantifiers (`\s+x\s*$`), on input with no length cap. Browser-only: low. RE2 engines (Go, Rust) are immune. Fix: cap the length, escape, or rewrite.

### 14. GraphQL documents built from strings
CWE-943 · high. Values interpolated into a document sent downstream. Fix: `variables`.

### 15. CSV / spreadsheet formula injection
CWE-1236 · medium; low when only the author opens the file. A cell starting `=`, `+`, `-`, `@`, tab or CR from a value a user wrote. Fix: prefix `'` in the one shared writer.

## Not here

XSS → `xss-scan`. URL targets → `ssrf-scan`. Paths and uploads → `file-access-scan`. Library versions → `deps-audit`. Secrets in logs → `data-exposure-scan`. Mass assignment → `@api-security-reviewer`.

## Not a finding

A constant. Validation in front of the sink on every route. Generated clients. Test payloads no shipped code imports. A mitigation the lockfile's version really has; unknown version → `[report-flagged]`.

## Output

```
injection-scan — lanes: node, python; absent: go, jvm, ruby, php, .net
1. src/db/orders.repo.js:58   [report-with-fix]  critical
   §2 — SET list built from Object.keys(patch). Source: PATCH /orders/:id body (src/routes/orders.js:56).
   Fix: build SET from an allow-list of columns. A05:2025 · CWE-89
Class coverage: §1 checked (14 hits → 0) · §2 checked (3 → 1) · §3 N/A (no document store) · … all fifteen
```

`[report-with-fix]`: traced end to end. `[report-flagged]`: one link unproven, named in the row. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`; a group that did not run is never `checked`.

A critical or high row is confirmed only after a second reader passes it through [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
