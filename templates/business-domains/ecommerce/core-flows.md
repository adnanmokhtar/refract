# Ecommerce: core flows

## Buy

- The server works out price, discount, tax and shipping again when the order is placed.
- Stock shown in the cart is information. It is **taken when the order is placed**, in one atomic step; the loser is told before paying.
- **When is stock held? Write it down.** At checkout start with a time limit suits most; in the cart, also with a limit, suits scarce goods.
- One key per checkout, so one press or five make one order.
- The provider's webhook makes the payment true. The return page only shows a result: the buyer may never reach it.
- Paid with no order, or an order whose payment failed late: a job compares the two and settles or refunds.

## Fulfil

- The carrier says "delivered", not an operator clearing a list.
- Part shipments: capture and invoice usually follow what shipped.
- Undelivered goods come back: restock, tell the buyer, refund or send again.

## Cancel

Free until picking starts; it releases the stock **and** voids or refunds. After picking it is a return.

## Return and refund

- Restock or scrap is decided at inspection, not at refund.
- To the original payment method unless the buyer agrees otherwise. Cash on delivery needs another way to pay back.
- Decide who pays return shipping, whether outbound shipping is refunded (EU withdrawal: yes, the standard rate), and how an order discount is shared over the returned lines.
- Refunded without a return, and returned without a refund, are both normal; reports keep them apart.

## Dispute

The bank takes the money first; answer by its deadline or lose. A disputed order must not also be refunded by hand.

## Guests

A guest tracks by a signed link. Orders join an account only after the email is verified. At sign-in the guest cart merges into the saved one, up to stock.

**Cannot be undone:** goods handed to the carrier · a captured payment (refund, at a cost) · an issued invoice (credit note only).
**Safe to repeat:** place order · capture · cancel · refund · every payment and carrier webhook, also late or out of order.
