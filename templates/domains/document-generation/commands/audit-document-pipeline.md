---
description: "Audits how invoices, contracts, statements and other PDF or DOCX files are made: a file that reads server files, another customer's document, an invoice that changes later, a drawing that hangs. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-document-pipeline [document type or path | whole repo]

Can a document leak, attack us, or say tomorrow something else than it said today? Reads code and settings only. It never draws a document, sends test text to a server or opens an address it finds.

Find every drawing: browsers (`puppeteer`, `playwright`, `gotenberg`), HTML converters, office converters, PDF and DOCX libraries; then templates, container files and network rules, storage and download routes. None found: say so, never "safe". Put `.claude/lenses/document-generation-review.md` to each document type, then:

- **Follow one customer-typed field** (name, address, note, logo address) into the page, headers, footers, file names and emails. What happens to `<img src="http://169.254.169.254/">`, `{{7*7}}` and `javascript:` at each step, and which line stops it?
- **Follow one issued document through time**: the customer moves, the price changes, the template changes, someone downloads again. Does the file stay the same?

What refutes: escaping on by default in the engine, no way out in the network rules, an ownership check in a guard. A setting you cannot see (a cluster rule) stays, as `Unconfirmed`. With the business pack, take invoice law, numbering and credit notes from `tax-invoice-scan`.

## Report

```
## /audit-document-pipeline: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <types read> of <types found>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <document>  <who reads or loses what, how>
  Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Document | Drawn by, where | Network, files, scripts | Data as values | Limits | Stored once | Download checked |
## What to do next
```

Inside addresses, code from text, and other people's documents first; a line per finding. An open one of those is **NO-GO**. An engine whose closed walls you could not see makes **GO-UNVERIFIED (n)**. Neither: **GO**.
