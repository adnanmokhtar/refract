# Precedents: Business (money rules, tax and documents, ledger, reports, lifecycle, cycles)

The verifier opens this for a business candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Business. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, a policy row, a dated
authority document or a run. Numbers are stable.

**Business owns the rule; others own the shape.** Float arithmetic is code-quality's, the wire backend's, columns and races on them database's, a price or total the client chose
and double spending security's, dedupe and outbox distributed's, screens ui-ux's.

## The claim, restated

> Under **[the declared rule and its source, or `UNDECLARED`]**, **[checkout, refund, renewal, posting, report, webhook, deletion]** runs **[file:line]** and gives **[the amount,
> document, figure or state]** where the rule says **[the expected one]**, for **[the input: a tie, two coupons, a day-31 anchor, a replay, a 23:30 row]**.

Refute the rule first: is it written, or does the code carry two rules for one amount **and one kind of customer**? Two kinds with two rules is how such a business works. A rule recalled from
memory (a rounding level, a retention period) is refuted until its source and date are cited. No rule: a policy gap, not a fault.

## Money and pricing

1. **A decimal read as a string is right.** Flips: converted to a number on the way to a charge, refund or posting.
2. **Half-up, declared once, is a policy.** Flips: a second service, the PDF or a report rounds the same amount otherwise, or an upgrade changed the default.
3. **Tax rounded per line is legal where the country allows.** Flips: the document fails the authority's sum rule, or two paths round at different levels.
4. **`toFixed` in the view is display.** Flips: parsed back, stored or sent. 5. **An authority's payload format** is its own. Flips: read back into sums.
6. **One documented currency needs no currency column.** Flips: a second is accepted anywhere, or one without 2 decimals.
7. **A fixed VAT rate in one country,** dated and stored on each line, is fine. Flips: read at render time, or a second country.
8. **A tax engine given the address and tax code** is fine. Flips: either is missing, or a second path computes tax. 9. **The billing platform's proration** is its own. Flips: the app recomputes it, adds months from the last period instead of the anchor, or turns it off on upgrades with no policy.
24. **A landing page that calls the same repeat-safe fulfilment** after a server check is fine. Flips: it trusts the query string.
25. **A price accepted but recomputed** is fine. Flips: it reaches the charge or the stored total. 26. **The provider bounds refunds on its own path only;** wallet and store credit still need a bound.

## Ledger and records

10. **A deferred balance trigger** covers every writer. Flips: not per currency, a second line table, or not initially deferred.
11. **Memo and reconciled fields may change;** pending entries too. Flips: amount, account, currency, direction or date of a posted entry.
12. **A unique source key makes posting repeat-safe.** Flips: the key is made at retry time, or lives in code only (Stripe may drop keys after 24 h).
13. **A balance cache written with the posting, plus a drift check,** is fine. Flips: another writer, another transaction, or no check. 14. **Clearing and liquidity accounts go negative.** Flips: a customer, merchant or courier wallet with no limit policy.
15. **Drafts change; issued documents do not.** Flips: one writer lacks the guard, or it was already sent. 16. **Gaps in internal ids are fine.** Flips: that id is printed as the legal number where the law wants no gaps.
17. **Invoices kept after erasure** with other personal data masked is right. Flips: issued records are deleted, or required buyer fields blanked.

## Reports and time

18. **A child aggregated before the join** does not double. Flips: the summed column is the parent's and the join multiplies it. 19. **Gross and net are two metrics.** Flips: one label, two definitions; or March's figure changes in April.
20. **A documented UTC day for one zone** is fine. Flips: a tenant or store has a zone field, or the product sells across zones. 34. **`count(*)` at the counted grain** is right. Flips: the label names the parent.
35. **An operational figure** needs no match with the books. Flips: called revenue, payout or balance, or feeds an invoice. 36. **A UTC axis that says so** is fine. Flips: it drives a tenant's report, a cutoff, limit or payout day.
37. **A maintained holiday calendar** is fine. Flips: a list nobody owns, or a hard-coded weekend where it is Friday and Saturday.

## Lifecycle

21. **A write inside the state machine, an audited repair or a migration** is no bypass. Flips: direct writes are allowed and a service makes one. 22. **An explicit ignore list is handling.** Flips: a subscribed type in neither list, or a late event mapped onto a settled state.
27. **"Refund without return"** as written policy is fine. Flips: a report counts both. 28. **A date-only value** has no zone fault. Flips: compared with an instant.
29. **A declared, recorded reversal** is no re-open. Flips: an unnamed role can do it, or nothing is recorded. 30. **Documented legacy states** are fine. Flips: something still writes or branches on them.
31. **Draft/published toggles need no history.** Flips: money, order, access or consent. 32. **A status with no declared set** is a gap. Flips: two spellings, or a branch on a value nobody writes. 33. **A shared literal (`'pending'`)** proves nothing until read.

## Cycles

23. **Signed, sent, filed: no inverse is owed.** Flips: policy says reversible and only a ticket does it. 38. **The mail provider adds unsubscribe headers:** read its docs. Flips: the feature is off, or marketing sent as transactional.
39. **A provider's cancel portal** is an inverse when linked. 40. **The inverse belongs to the forward's role.** Flips: a user acts in the screen and the undo is admin-only. 41. **A command is no resource:** no delete owed. Flips: it creates something the user keeps. 42. **In-app account deletion** is mobile's; the web path and data export are still owed.

## Posting

43. **No money, document, books, state or duty harmed** is Hardening. 44. **Each row carries its rule, metric or graph and its source.** 45. **One helper is one finding.**
46. **A business decision is not a code fix** (rounding, discount order, tax point, retention, overdraft): name it and stop.

## Do not dismiss with

"We use Decimal" (which mode, where, and the PDF?) · "append-only by convention" (show the trigger or grant) · "totals match on screen" (run the authority's validator) · "users can email support" (no inverse for a self-serve action).
