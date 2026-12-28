---
name: data-exposure-scan
description: "Checks what an app leaks through answers, logs, traces and URLs: error text, stack traces, debug or metrics pages, too many fields, account guessing, secrets or personal data in logs, cached private pages."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: data-exposure-scan

The running app hands out what it should keep, in a response, a log, a trace, a URL or a served file.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/data-exposure-scan.sh <root>`; group **N** feeds class **§N**. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- Open the file of each stack found: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md).
- Judge the config **production** loads: a debug flag that defaults to on is on wherever nobody set it. Some leaks have no line to find (a framework's default handler, docs page, header): the missing override is the finding.
- Set `MODELS='user|<name>'` and run again when 4b names other models.

## Classes (the number is the §)

Severity follows what leaks: a stack trace with a connection string is high, one with a path is low.

1. **Raw exception content in a response.** **Stored, then served:** a catch that copies raw text into a job's `lastError` other members see (1c). **Stored is enough:** driver and HTTP errors carry bound values, addresses and bodies, so raw text kept in a row is a finding (CWE-532) even when nothing serves it. Fix: detail in the log with a request id, a fixed code in the answer and the row.
2. **Debug mode in production**, on or on when unset.
3. **Debug, admin, metrics and docs surfaces:** which listener, which guard, which switch turns it off. A route that returns the environment or config counts.
4. **Over-returning responses:** a 4b field on a model with no 4c line that some handler sends whole. An ORM `include` adds every scalar. Follow every 4d read to its response.
5. **Account and resource enumeration:** also **time** (the unknown-user branch returns before the hash runs), and a field check after the lookup (422 against 409).
6. **Secrets and personal data in logs.** **Redaction present is not complete:** every header and query name in 6d and 7b that the redact list lacks is a candidate; compare two redactors with each other. Outside its reach: a body turned into text in the message (6e), traces (6f), the proxy's own log (6g). Prompts and completions (6i); counts and ids are fine. A hash of an email or an id is not redaction.
7. **Credentials in URLs.** Then follow the address: a request log, a failed outbound call or a trace that writes it whole is a §6 finding of its own, as redaction by field name does not see inside it. OAuth `code` and `state` belong there.
8. **Fingerprinting headers**, low, once per app.
9. **Private responses cacheable:** a page or cache key without the user in it.
10. **Internal files served:** committed under a served folder, a mount on the project root, a deploy that copies the checkout.
11. **GraphQL schema disclosure**, field suggestions too.
12. **Error codes that disclose decision state:** `err.name` of a token check, a forwarded upstream body.
13. **Timing-unsafe secret comparison**, often right in one place and wrong in another. A plaintext token looked up in the database: store its hash.

Not here: forged log lines → `injection-scan` §10. Bundle and source maps → `xss-scan`. Personal-data law → `@data-privacy-reviewer`.

## Output

```
data-exposure-scan — roots: api, web
1. src/app.js:46   [report-with-fix]  high · A10 · CWE-209
   §1 — the global handler returns err.message and err.stack to every caller; a failed query shows its SQL.
   Fix: log with the request id; answer { error: "internal_error", requestId }.
Class coverage: §1 checked (6 hits → 1) · §11 N/A (no GraphQL) · … all thirteen
```

Say what leaks and to whom. `[report-flagged]` names the runtime fact still to confirm. §6 names each sink read; one not read makes it `blocked`. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
