# Ecommerce: core flows

## Buy

Product → cart → address → shipping method → tax and total shown → payment → order → confirmation.

- **The server works out price, discount, tax and shipping again when the order is placed.** The cart's numbers are only an estimate.
- Stock is checked in the cart for information and **taken when the order is placed**, in one atomic step. Two buyers and one unit: one wins, the other is told before paying.
- One press or five make one order: the client sends one key per checkout.
- The payment provider's webhook is the truth. The buyer may close the tab before the return page, so that page only shows a result.
- Paid but no order, or an order whose payment failed late: a job compares the two and settles or refunds.
- Mail and stock messages leave after the order is committed.

**Decide and write down: when is stock held?** At checkout start with a time limit suits most. In the cart suits scarce goods, also with a limit.

## Fulfil

Pick → pack → label → handed over → tracking → delivered.

- The carrier says "delivered", not an operator clearing a list.
- Part shipments: capture and invoice follow what the policy says, usually what shipped.
- Undelivered goods come back: restock, tell the buyer, refund or send again.

## Cancel

Free until picking starts. It releases the stock **and** voids or refunds the payment. After picking it is a return.

## Return and refund

Request → approve → label → receive → inspect → refund, exchange or refuse → restock or scrap.

- The refund goes to the original payment method unless the buyer agrees otherwise. Cash on delivery needs another way to pay back.
- It never exceeds what was captured less earlier refunds.
- Decide who pays shipping back, whether outbound shipping is refunded (EU withdrawal: yes, the standard rate), and how an order discount is shared among the returned lines.
- Refunded without a return, and returned without a refund, are both normal. Reports keep them apart.

## Dispute

The bank takes the money first. You answer with proof of delivery and messages by its deadline, or lose. A disputed order must not also be refunded by hand.

## Guests

A guest tracks an order by a signed link. Orders join an account only after the email is verified. A guest cart merges into the saved one at sign-in: add quantities, up to stock.

## Cannot be undone

Goods handed to the carrier · a captured payment (only refunded, at a cost) · an issued invoice number (only a credit note) · a sent message.

## Must be safe to repeat

Place order · capture · cancel · refund · every payment and carrier webhook, which may come twice or out of order.
