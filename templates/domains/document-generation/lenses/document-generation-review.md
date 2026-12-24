# Document lens: domain `document-generation`

Read by `@security-auditor` on top of its own review. Cite `path:line`; say who reads what. "We write the template" clears nothing: the data is the customer's. With the business pack, take invoice law, numbering and credit notes from `tax-invoice-scan`.

## Checklist

**The engine**
- Which engine, with which flags? Still maintained?
- What stops page content from reaching an inside address, the internet or `file://`: a network rule, or only a filter in the page?
- Do scripts run in the page? Does the process hold app secrets?
- Can it open an address a user gave? Is a context shared between tenants?

**The template**
- Does it come from the repo, or from the database or a user?
- Can user text become template source? Is escaping on, and off for which fields?
- User values in a link, style, image address, header, footer or file name?
- DOCX, XLSX, CSV: macros, outside links, cells that start a formula?

**Limits**
- Are rows and images counted before drawing? Time, memory, pages?
- At the limit, does the browser process die?
- Does a request wait for it?

**The issued document**
- Are number, date, data and template version saved at issue? Is the file stored and served again?
- Can a new template or price change it? Can a second click make another?
- `new Date()`, server language or float sums inside?
- Does the total equal the ledger? Do Arabic and long names print right?

**Hand-out**
- Private, under the tenant, with a name nobody can guess?
- Is the person checked on each download? How long does the link live?
- Are both recorded?

## Severity

- **BLOCKER**: page content can reach network or files; user text as template, or unescaped; no limit; heavy drawing inside a request; public, guessable or other tenant's document; download with no check on the person; issued document drawn again from live values.
- **HIGH**: fonts or images from outside; no record of downloads; personal data in the queue; engine without security fixes.
