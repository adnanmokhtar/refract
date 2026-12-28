---
name: injection-scan
description: "Checks code for injection: SQL, NoSQL, shell commands, eval, templates, XML, LDAP, deserialization, prototype pollution, ReDoS, CSV formulas. Follows user input to each interpreter and says what makes it safe. Not for HTML in a page (xss-scan)."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: injection-scan

A value an attacker controls reaches an interpreter and is read as code instead of data.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/injection-scan.sh <root>`; group **N** feeds class **§N**, and group 16 lists the entry points. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- Open one file per stack in the manifests: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md): the raw hatches and their safe twins.
- Read every file in 4d whole: `const run = promisify(exec)` hides the call.
- `scripts/`, `tools/` and `bin/` close as one line only after you checked that no image, job or route runs them. Shipped code is never closed in bulk.

## The taint rule

**Sources** beyond the request: queue, webhook and socket payloads (a signature proves the sender, not the content), imported files, model output (`completion-sources.txt`), and **stored values a user once wrote**: trace the column to its writer.

**What ends it:** a bind parameter, an argv array with no shell, a safe loader, a fixed template with the value as context, a parse to int, UUID, bool, date or enum that rejects failure, a map from input to a server constant.

**What does not:** escaping or quoting helpers, deny-lists, a WAF, client checks, a length or `IsString` check. An escaped sink is still reported, one step lower, `[report-flagged]`. LDAP is the exception: its encoder is the fix. Only an administrator can reach the source: one step lower.

## Classes (the number is the §)

1. **SQL injection.** A tagged template binds; the same text passed to `query(...)` does not. In stored procedures `EXECUTE '…' || col` splices, `format('%I')` and `USING` bind. A dump written as text with doubled quotes is safe only when the file pins `standard_conforming_strings = on`.
2. **Non-bindable identifiers:** `ORDER BY`, direction, table, column, often `LIMIT`; object keys used as columns (`Object.keys(body)` in a `SET` list). An allow-list map; quoting an identifier alone still exposes any column. 2c brings migrations back in scope.
3. **NoSQL injection:** `{"$ne": null}`. SQL ORMs with operator objects have the same hole.
4. **OS command injection**, `shell: true` with an argv included.
5. **Argument injection:** a value starting with `-` becomes an option, or a coder prefix (`msl:`) for ImageMagick. `--` before the value (git: `--end-of-options`). `escapeshellarg` does not help.
6. **Code and expression-language injection.** Saved formulas, rules and filters count. A sandbox library or a character filter is not a fix; a handler map or a real grammar is.
7. **Server-side template injection (SSTI):** the user controls the template text or the view name. `render(view, req.query)` counts. Hand-made `{{var}}` replacement (7c) is low.
8. **XXE**, also through SOAP, SAML, SVG, office files, feeds, XSLT.
9. **LDAP and XPath injection.**
10. **Header, email-header and log injection.** Most runtimes reject CR/LF in a header (check the version); a JSON logger escapes.
11. **Insecure deserialization:** the source hides in cookies, caches, queues, model files. A signature is not the fix; another format is.
12. **Prototype pollution:** read each 12b function for the guard, and the body parser's defaults.
13. **ReDoS:** nested (`(a+)+`) or adjacent overlapping quantifiers (`\s+x\s*$`) with no length cap. RE2 engines (Go, Rust) are immune; browser-only is low.
14. **GraphQL documents built from strings**, sent downstream.
15. **CSV / spreadsheet formula injection:** a cell starting `=`, `+`, `-`, `@`, tab or CR. Prefix `'` in the one shared writer.

A mitigation counts when the lockfile's version really has it; unknown version → `[report-flagged]`.

## Output

```
injection-scan — lanes: node, python; absent: go, jvm, ruby, php, .net
1. src/db/orders.repo.js:58   [report-with-fix]  critical
   §2 — SET list built from Object.keys(patch). Source: PATCH /orders/:id body (src/routes/orders.js:56).
   Fix: build SET from an allow-list of columns. A05:2025 · CWE-89
Class coverage: §1 checked (14 hits → 0) · §2 checked (3 → 1) · §3 N/A (no document store) · … all fifteen
```

`[report-with-fix]`: traced end to end. `[report-flagged]`: one link unproven, named in the row. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
