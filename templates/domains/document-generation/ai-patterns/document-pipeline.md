---
name: document-pipeline
description: "Pattern: document generation, drawn once by a closed browser, stored, and handed out after a check"
kind: ai-pattern
---

# Pattern: document pipeline

**Use it** for invoices, contracts, statements, certificates and labels made from customers' data on the server. **Not** for a table of rows (send CSV or XLSX through reporting), or for a page the person prints from their own browser. For a simple fixed layout, a PDF library without a browser removes most of the danger below.

```ts
// Issue: the number, the data and the wish to draw are saved together. This is the document.
await db.transaction(async (tx) => {
  const doc = await documents.insert(tx, {
    tenantId, type: "invoice", sourceId: order.id, number: await numbers.next(tx, tenantId, "invoice"),
    data: snapshotOf(order), issuedAt, templateVersion: "invoice@7", locale: "ar-EG", timeZone: "Africa/Cairo",
  });                                                   // unique (tenant_id, type, source_id): two clicks, one invoice
  await outbox.insert(tx, { topic: "document.draw", documentId: doc.id });
});

// Worker: runs in a container with no way out to the network and no app secrets.
async function draw(documentId: string) {
  const doc = await documents.get(documentId);
  if (doc.fileKey) return;                              // drawn already
  if (doc.data.lines.length > MAX_LINES) return documents.fail(doc.id, "too many lines");

  const html = templates.render(doc.templateVersion, doc.data);   // file from the repo, escaping on
  const browser = await puppeteer.launch();
  const stop = setTimeout(() => browser.process()?.kill("SIGKILL"), 20_000);
  try {
    const page = await browser.newPage();
    await page.setJavaScriptEnabled(false);
    await page.setRequestInterception(true);
    page.on("request", (r) => (isBundled(r.url()) ? r.continue() : r.abort()));   // second wall, not the only one
    await page.setContent(html, { waitUntil: "load" });
    const pdf = await page.pdf({ format: "A4", printBackground: true });
    const fileKey = `documents/${doc.tenantId}/${doc.id}.pdf`;
    await files.put(fileKey, pdf);
    await documents.markDrawn(doc.id, { fileKey, sha256: sha256(pdf) });   // WHERE file_key IS NULL
  } finally { clearTimeout(stop); await browser.close().catch(() => {}); }
}

// Download: look up inside the tenant, check the person, record, then a short link.
const doc = await documents.findFor(session.tenantId, id);
if (!doc || !(await can(session, "read", doc))) throw new NotFoundError();
await audit.record({ actor: session.userId, action: "document.download", target: doc.id });
return files.signedUrl(doc.fileKey, { expiresIn: 300, downloadName: `invoice-${doc.number}.pdf` });
```

## The choices

- **Same bytes or same file.** Two drawings are rarely the same to the byte: dates and ids inside the PDF, fonts and the browser version differ. So the stored file is the original and its hash proves it. Keep data and template as the way back if the file is lost.
- **Drafts and labels** may be drawn again. Give them a key from the data and template version, and mark drafts as drafts.
- **Formats.** For DOCX, escape XML and forbid templates with macros or outside links. In XLSX and CSV a cell that begins with `=`, `+`, `-` or `@` runs as a formula.
- **Text with formatting from a user**: clean it with an allow-list before it is stored in the snapshot.
- **Preview in the browser**: serve it from another origin, or in a sandboxed frame.
- **How long.** The law sets the years for invoices; the personal data in other documents ends sooner (`.claude/rules/data-retention.md`).

## What goes wrong

| Seen | What it does |
|---|---|
| the file is keyed by data and template version | after a template change the customer's old invoice looks different |
| `Promise.race` with a timer | the request ends, the browser runs on |
| page limit checked on the finished PDF | memory was gone before |
| signed link made from an account id in the request | anyone reads anyone's statement |
| the whole snapshot in the queue message | personal data where few guards are |

Rule: `.claude/rules/document-generation-discipline.md`.
