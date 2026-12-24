---
name: tax-invoice-scan
description: "Use when asked to check tax, VAT, invoices, receipts, credit notes or e-invoicing before a release, a new country or a rate change. Finds fixed or undated rates, a wrong tax base, totals that do not add up, editable issued invoices, unlinked credit notes, unvalidated e-invoices and broken chains."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: tax-invoice-scan

The authority sets the rate and its date, what is taxed, how totals round, and that an issued document never changes. **Never state an authority's rule from memory:** cite its own dated document, or the row is Unconfirmed.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/tax-invoice-scan.sh <server root>...`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go-dotnet.md`. For e-invoices or a tax engine, also `references/authorities.md`.
- **Write the tax policy first**, `$OUT/tax-policy.md`: countries served, where rates live and how they are dated, tax inside or on top of prices, rounding level (line, category, document) and the rule that allows it, issue date and zone, e-invoice standard, chain fields, each with its source. List every place that computes tax (cart, checkout, invoice, PDF) before judging one.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 TX-1, high: does the rate follow the document's date?** A constant, a setting edited in place, a dated table or an engine? Looked up at the tax date, or "now" on a reprint? Words: `VAT_RATE`, `taxRate`, `rates.`. **Safe:** the rate is stored on each line; one country with dated config *and* the stored rate. **Proof V458:** documents dated the day before and after a change.

**§2 TX-2, high: is the right amount taxed?** Discounted net, or the price before the discount? Shipping as the policy says? From a price with tax inside, is it carved out (`base × r / (1 + r)`), never added? Words: `tax =`, `(1 + rate)`, `inclusive`. **Proof V459:** a table of discount × shipping × inclusive × exempt through the real function.

**§3 TX-3, medium: does each price say whether tax is inside?** Do price list and line carry the flag, and do cart, invoice and PDF read the same one? Words: `inclusive`, `taxBehavior`. **Proof V459.**

**§4 TX-4, high: do printed totals equal printed lines?** Do all paths round at the declared level? Are totals built from the rounded parts the document lists? Words: `round`, `taxTotal`. **Safe:** rounding per line where the national rule allows it. **Proof V457**, then **V462:** the validator exits 0.

**§5 TX-5, high: is the buyer's case kept?** Is tax chosen from where buyer and seller are, or one rate per order? Does a zero carry its reason? Words: `reverse_charge`, `exempt`, `country`. **Safe:** one country, written down; an engine given the address and tax code. **Proof V457:** a domestic, an exempt and a reverse-charge buyer.

**§6 TX-6, medium: is tax shown in the national currency?** Does a foreign-currency document also state the tax in the authority's currency, with the rate used (VAT Directive Art. 230)? Words: `currency`, `accountingCurrency`. **Safe:** documents in one currency only. **Proof V462.**

**§7 IV-1, critical: can an issued document change?** Every writer (services, admin, raw SQL, bulk updates, delete routes): limited to drafts? Amounts, lines, tax and parties count; `pdf_url`, `sent_at` and export stamps do not. Words: `Invoice` with `update`, `delete`, `nativeUpdate`. **Safe:** drafts; a void before sending, where the authority allows it (cite). **Proof V460:** edit an issued document through each writer; all refuse.

**§8 IV-2, high: is a credit note tied and bounded?** Does it carry the original's id, and is the sum of credits kept within the original in the same transaction? Words: `credit_note`, `referenceUUID`, `BillingReference`. **Proof V461:** credit 60% twice; the second is refused.

**§9 IV-3, high: is the e-invoice ever validated?** For each standard the code builds, does CI or a test run the authority's validator on a built document *and* check its exit code? Words: `Invoice xmlns`, `ubl`, `xrechnung`, `zatca`, `validator`. **Proof V462.**

**§10 IV-4, high: is the chain kept?** If the authority links documents (previous hash or id, a counter per device), is the previous value read from the last *saved* one, in a transaction that serves one issuer at a time? Ever empty after the first, or recomputed on retry? Words: `previousUUID`, `previousHash`, `counter`. The rule not read: Unconfirmed. **Proof V480:** many issues give one chain, no gap or reuse; then V462.

**§11 IV-5, medium: is anything read at print time?** Is the issue date stamped once, in the authority's zone, or `now` in the builder? Are the seller's and buyer's tax ids stored on the document, or read from live settings? Words: `new Date()`, `issueDate`, `settings.taxId`. **Safe:** a date-only issue date. **Proof V457:** print, change settings and clock, print again: identical.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); versions came from the lockfile and the rule from the authority's document; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): gapless legal numbers (database `schema-integrity-scan` §11: give it the country's rule; gaps in internal ids are fine); cascades from a user into invoices (`schema-integrity-scan` §2); float money (code-quality `correctness-smell-scan`; a decimal in the authority's own payload format is not float money); numbers changed on the wire (backend `wire-format-scan`); page layout. In this pack: rounding mode and discounts `pricing-rule-scan` §1, §4, §6; invoices erased by a deletion `ledger-scan` §8.

## Report

Per finding: `file:line` · §, `BIZ-` id, severity · the policy row it breaks (or `UNDECLARED`) and its source · the document and what came out · the fix in the project's own tax module.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §11: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- Run no validator the project does not already carry (some have terms to accept) and send nothing to an authority, live or test: `NOT-RUN (why)`.
- Never propose skipping the validator, a wider tolerance, a new golden invoice beside the code change, or editing an issued document.
- A rate, tax date, rounding level or document format is the owner's decision: name it and stop.
