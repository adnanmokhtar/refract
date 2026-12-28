# Ecommerce: anti-patterns

## Money

- An old order recomputed from today's catalogue.
- Coupon, sale and free shipping that together go below cost, or below zero, with no written order of application.
- An order discount not shared over lines, so a partial return refunds too much. The rounding cent has no home.
- The line edited to show a refund. The refund is its own event.
- Cash on delivery counted as income when it ships.

## Stock

- Holds with no expiry: "out of stock" while units sit in dead carts.
- A cancelled, failed or refused order that never gives its units back, or gives them back twice.
- A refund that restocks damaged or never returned goods.
- A bundle sold while one part is missing.

## Orders and payments

- Cancelled while the payment stays captured.
- The order created only on the "thank you" page.
- A webhook whose amount and currency are not compared with the order.
- An earlier "paid" event that arrives late and overwrites "refunded".
- Capture that fails days after authorisation, unnoticed: goods gone, no money.
- Capture, void or refund in the provider's dashboard with no way back into your record.

## Around the sale

- Payment fails and the cart is gone.
- A saved card or marketing consent ticked in advance.
- A mail for an order that was rolled back.
- Sequential order numbers as the only key to a tracking page: anyone reads the next customer's address.
- Weight or size missing on a product, so shipping is priced at zero.
- Return terms or a restocking fee first seen in the refund.
- Marketing sent from the address that sends receipts: complaints then block the receipts.

## Catalogue

- Every filter combination open to search engines.
- A product address reused for another product.
- In a chain, search or filters that return another store's goods.
- Reviews from people who never bought, shown as verified.
