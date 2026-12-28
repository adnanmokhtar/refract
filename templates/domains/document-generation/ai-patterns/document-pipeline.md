---
name: document-pipeline
description: "Pattern: document generation, drawn once by a closed browser, stored, and handed out after a check"
kind: ai-pattern
---

# Pattern: document pipeline

For invoices, contracts, statements, certificates and labels made on the server from customers' data. For a simple fixed layout, a PDF library without a browser removes most of the danger below.

1. **Issue**, in one transaction: number, date, snapshot of the data, template version, language, time zone, and an outbox row to draw. Unique (tenant, type, source): two clicks, one invoice. This row is the document.
2. **Draw**, in a worker with no way out to the network and no app secrets: count lines and image sizes first, render a reviewed template from the repo with escaping on, print, store the file with its hash `WHERE file_key IS NULL`.
3. **Download**: find it inside the tenant, check this person, record it, give a link that ends soon (`THR-TOKEN-TTL`).

## Facts

- **Chrome has no "disable network" flag.** The wall is outside the browser; request interception that allows only bundled files is the second wall. `setJavaScriptEnabled(false)`. `--no-sandbox` only in a container that is already closed.
- **Stopping**: `Promise.race` with a timer ends the request while the browser runs on. Kill the process. A page limit checked on the finished PDF is too late for memory.
- **`wkhtmltopdf` is archived** and gets no security fixes.
- **Escaping protects text**, not a link target, style or script: allow only `https:` links and no user values in CSS. Formatted text from a user passes an allow-list before it enters the snapshot.
- **Same bytes or same file.** Two drawings are rarely the same to the byte (dates and ids inside the PDF, fonts, browser version), so the stored file is the original and its hash proves it. A file keyed by data and template version changes the customer's old invoice at a template change.
- **Drafts and labels** may be drawn again, keyed that way, and marked as drafts.
- **Fonts**: bundled, and tested with the text you print; one without Arabic prints boxes. Language, direction, time zone and currency are set, never the server's.
- **Money** is added in minor units from the saved lines and compared with the ledger.
- **Formats.** DOCX: escape XML, forbid macros and outside links. XLSX and CSV: a cell beginning with `=`, `+`, `-` or `@` runs as a formula.
- **Preview** from another origin, or in a sandboxed frame.
- The queue carries the document's id, not the snapshot.
