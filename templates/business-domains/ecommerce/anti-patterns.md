# Ecommerce: anti-patterns

## Money

- Coupon, sale and free shipping that together go below cost, or below zero, with no written order of application.
- An order discount not shared over lines, so a partial return refunds too much. The rounding cent has no home.
- Cash on delivery counted as income when it ships.

## Stock

- Holds with no expiry: "out of stock" while units sit in dead carts.
- A cancelled, failed or refused order that never gives its units back, or gives them back twice.
- A refund that restocks damaged or never returned goods.
- A bundle sold while one part is missing.

## Orders and payments

- A webhook whose amount and currency are not compared with the order.
- An earlier "paid" event that arrives late and overwrites "refunded".
- Capture that fails days after authorisation, unnoticed: goods gone, no money.
- Capture, void or refund in the provider's dashboard with no way back into your record.

## Around the sale

- Payment fails and the cart is gone.
- A saved card or marketing consent ticked in advance.
- Sequential order numbers as the only key to a tracking page: anyone reads the next customer's address.
- Weight or size missing on a product, so shipping is priced at zero.
- Return terms or a restocking fee first seen in the refund.
- Marketing sent from the address that sends receipts: complaints then block the receipts.

## Catalogue

- A product address reused for another product.
- In a chain, search or filters that return another store's goods.
- Reviews from people who never bought, shown as verified.
