---
name: tax-invoice-scan
description: "Finds tax at the wrong rate, date or base, totals that differ from the printed lines, issued invoices that can still change, credit notes above the original, and e-invoices never validated. Use before a new country, a rate change or an audit."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: tax-invoice-scan

Right when the document says what the authority's rule says for its date, and says the same thing for ever. **Never state an authority's rule from memory:** cite its own dated document, or the row is Unconfirmed.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/tax-invoice-scan.sh <server root>...`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". Up to about 60 files, or no Bash: read them whole instead.

**First write `$OUT/tax-policy.md`**, each line with its source: countries served, how rates are dated, tax inside or on top of prices, rounding level (line, category, document) and the rule that allows it, issue date and zone, e-invoice standard, chain fields. List every place that computes tax (quote, checkout, invoice, print) before judging one.

Ask each at every place it applies, in every service:

| § | Class | Question |
|---|---|---|
| 1 | TX-1 high | Is the rate fixed, or looked up "now" on a reprint, instead of dated and stored on the line? |
| 2 | TX-2 high | Is tax taken before the discount, or added to a price that includes it (carve out `base × r / (1 + r)`)? |
| 3 | TX-3 medium | Does a price not say whether tax is inside, or do two places read it differently? |
| 4 | TX-4 high | Do printed totals differ from the rounded lines printed above them? |
| 5 | TX-5 high | Does an exempt, foreign or reverse-charge buyer get the home rate, or a zero with no reason? |
| 6 | TX-6 medium | Does a foreign-currency document lack the tax in the authority's currency, with its rate (VAT Directive Art. 230)? |
| 7 | IV-1 critical | Can any writer (admin, raw SQL, bulk, delete route) change an issued document's amounts, lines, tax or parties? File links, sent and export stamps may change. |
| 8 | IV-2 high | Can a credit note lack its original's id, or all of them together exceed it (bounded in one transaction)? |
| 9 | IV-3 high | Is an e-invoice built with no CI step that runs the authority's validator *and* checks its exit code? |
| 10 | IV-4 high | Is the previous hash, id or counter empty, recomputed on retry, or not read from the last *saved* document with one issuer at a time? |
| 11 | IV-5 medium | Are the issue date or a party's tax number read at print time? |

`references/authorities.md` holds each e-invoice standard and its validator. Library names to search for: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go-dotnet.md`.

## Prove, report

- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `tax-invoice-scan`). Run no validator the project does not already carry (some have terms to accept) and send nothing to an authority, live or test: `NOT-RUN (why)`.
- **Per finding:** `file:line` · §, `BIZ-` id, severity · the policy row it breaks (or `UNDECLARED`) and its source · the document and what came out · the fix in the project's own tax module. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** gapless legal numbers and cascades into invoices (database `schema-integrity-scan` §11, §2: give it the country's rule); float money (code-quality; a decimal in the authority's own payload is not float money); numbers changed on the wire (backend). In this pack: rounding mode and discounts `pricing-rule-scan` §1, §4, §6; invoices erased by a deletion `ledger-scan` §8.
- **Never propose** skipping the validator, a wider tolerance, a new golden invoice beside the code change, or editing an issued document. A rate, tax date, rounding level or document format is the owner's decision: name it and stop.
