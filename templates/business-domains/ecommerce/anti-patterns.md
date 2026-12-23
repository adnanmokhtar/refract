# Ecommerce: anti-patterns

What an ordinary code review does not see.

## Money

- Trusting a price, discount or total sent by the browser.
- Floating-point amounts, or adding two currencies.
- Recomputing an old order from today's catalogue.
- Coupon, sale and free shipping that together go below cost, or below zero. No order in which they apply is written down.
- An order discount not shared over lines, so a partial return refunds too much. The rounding cent has no home.
- Editing the line to show a refund. The refund is its own event.
- Counting cash on delivery as income when it ships.
- Test orders in the sales report.

## Stock

- Reading the stock, then writing it back: two buyers, one unit.
- Holds with no expiry: "out of stock" while units sit in dead carts.
- A cancelled, failed or refused order that never gives its units back, or gives them back twice.
- A refund that restocks goods which were damaged or never returned.
- A bundle sold while one part is missing.

## Orders and payments

- One status for order, payment and shipment.
- Cancelled while the payment stays captured.
- The order created only on the "thank you" page.
- A webhook that is not checked for its signature, its amount and currency, or for having been handled already.
- "Refunded" after an earlier "paid" event arrives late and overwrites it.
- Capture that fails days after authorisation, unnoticed: goods gone, no money.
- Capture, void or refund in the provider's dashboard with no way back into your record.

## Checkout

- Forced account.
- Shipping cost or duty shown at the last step.
- Address rules made for one country.
- A saved card, or marketing consent, ticked in advance.
- Payment fails and the cart is gone.

## After the sale

- A mail for an order that was rolled back.
- Order numbers in sequence as the only key to a tracking page: anyone reads the next customer's address.
- Weight or size missing on a product, so shipping is priced at zero.
- Return terms or a restocking fee the buyer first sees in the refund.
- Marketing sent from the address that sends receipts: complaints then block the receipts.

## Catalogue

- Every filter combination open to search engines.
- A product address changed with no redirect, or reused for another product.
- In a chain, search or filters that return another store's goods.
- Reviews from people who never bought, shown as verified.
