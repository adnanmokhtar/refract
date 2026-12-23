---
description: "Use when asked to audit, review or check how invoices, contracts, statements or other PDF and DOCX files are made: a file that reads inside addresses or server files, another customer's document, an invoice that changes later, a drawing that hangs. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-document-pipeline [document type or path | whole repo]

Can a document leak, attack us, or say tomorrow something else than it said today? Reads code and settings only. It never draws a document, sends test text to a server or opens an address it finds.

## How to run

1. **Find every drawing**: `rg -in "puppeteer|playwright|chromium|wkhtmltopdf|weasyprint|gotenberg|libreoffice|pdfkit|pdf-lib|itext|dompdf|tcpdf|docx|\.pdf\("`. Then the templates, container files and network rules, storage and download routes. None found: say so, never "safe".
2. **Read those files whole, freely, first**, from the button to the download. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/document-generation-review.md` to each document type in turn.
4. **Follow one customer-typed field** (name, address, note, logo address) into the page. Write what happens to `<img src="http://169.254.169.254/">`, to `{{7*7}}` and to `javascript:` at each step, and which line stops it. Follow it into headers, footers, file names and emails too.
5. **Follow one issued document through time**: the customer moves, the price changes, the template changes, someone downloads again. Does the file stay the same?
6. **Refute**: escaping on by default in the engine, no way out in the network rules, an ownership check in a guard. Drop a note only when you can quote it. A setting you cannot see (a cluster rule) stays, as `Unconfirmed`. With the business pack, take invoice law, numbering and credit notes from `tax-invoice-scan`.
7. Print everything that stands, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-document-pipeline: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <types read> of <types found>

<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <document>  <who reads or loses what, how>
  Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Document | Drawn by, where | Network, files, scripts | Data as values | Limits | Stored once | Download checked |

## What to do next
```

- "We write the template ourselves" clears nothing: the data in it is the customer's.
- Inside addresses, code from text, and other people's documents come first. Every finding has its own line.
- An open one of those is **NO-GO**. An engine whose closed walls you could not see makes **GO-UNVERIFIED (n)**.
