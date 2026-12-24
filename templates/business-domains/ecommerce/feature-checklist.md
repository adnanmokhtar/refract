# Ecommerce: feature checklist

## Shopper

- [ ] Product list with paging, sort, filters; search that tolerates typos and offers something when it finds nothing.
- [ ] Product page: variants, price, stock, delivery estimate, reviews; "out of stock" with a notify option, distinct from archived.
- [ ] Persistent cart; guest and saved cart merging on login.
- [ ] Guest checkout, with no forced account.
- [ ] Shipping, tax and total shown before payment; coupon field in cart and checkout.
- [ ] Address entry that warns and does not refuse; country first.
- [ ] Cards, wallets, and the local ways to pay: instalments, cash on delivery, bank transfer.
- [ ] Confirmation page and mail with a tracking link that needs no login.
- [ ] Self-service cancel before picking; return request after.
- [ ] Order history, reorder, invoice download, address book, saved payment tokens.
- [ ] Marketing preferences, data export, account deletion.

## Staff

- [ ] Order search by number, phone, email, name, tracking code.
- [ ] Manual order; limited edits, each recorded with before and after.
- [ ] Full and partial refund from inside the system, with an approval limit.
- [ ] Pick list, packing slip, labels, scan, bulk status.
- [ ] Stock receipt, count, transfer, adjustment with a reason; low-stock alert.
- [ ] Product import and bulk price change with preview.
- [ ] Coupons with minimum, scope, dates, limits per code and per customer, stacking rule.
- [ ] Customer block and notes; fraud hold queue; payment tries limited per card, address and IP.
- [ ] Dispute list with deadlines and evidence.

## Money and reports

- [ ] Payments matched to provider payouts, fees included; carrier cash matched to orders.
- [ ] Sales, refunds, tax and discounts per period, on one stated date basis; export for the accountant.
- [ ] Return rate, margin after shipping and returns, test orders left out.

## Things v1s commonly miss

- Refunds issued in the provider's dashboard, so the shop's own record is wrong.
- The tracking link in the first mail.
- Who changed this order, and what it said before.
- Cancel before picking without a support ticket.
- Failed and refused deliveries: what happens to stock and money.
- "Does not include duties" for buyers abroad.
- Low, exact stock shown, and stock the warehouse cannot find.
- Resending the invoice or confirmation.
- Redirects when a product address changes; a useful page when a product is gone.

## Things often over-built

- Loyalty points, subscriptions, B2B credit terms, before anyone asks.
- Several currencies while selling in one country.
- Recommendations by machine learning before "bought together" counts.
- Try-on in augmented reality; a supplier portal.
