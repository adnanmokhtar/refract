# Ecommerce: glossary

One seller, its own stock, the public buys. Many sellers with payouts is `marketplace`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Product / Variant** | the variant (size, colour) is what is sold, priced and stocked | draft, active, archived |
| **Inventory** | per variant **per location**: on hand, reserved, available = on hand minus reserved | moved by events, never typed over |
| **Cart** | a guest's or a customer's; prices in it are current, not promised | active, converted, abandoned, expired |
| **Order** | copies the price, tax, address and discount at the moment of buying | placed, paid, fulfilled, shipped, delivered, completed; cancelled |
| **Order line** | never edited after placement | |
| **Payment** | authorised is a promise; captured is money | pending, authorised, captured, settled; voided, refunded, failed |
| **Shipment** | an order may have several | label made, picked up, in transit, out for delivery, delivered; returned to sender |
| **Return** | goods come back; separate from the money | requested, approved, received, inspected, accepted or refused |
| **Refund** | money goes back, may be partial, may repeat up to what was captured | requested, approved, processed, failed |
| **Discount** | the amount taken off a line or order, with its reason | |

Order, payment and shipment each have **their own** status. One field for all three cannot say "paid, half shipped, partly refunded".

## Do not confuse

- **Cart total / order total**: the first is recomputed, the second is frozen.
- **Current price / unit price / line total**: the catalogue today; the price in this order; that times quantity less discount.
- **Promotion / coupon / discount**: the rule; a code that triggers it; what it took off.
- **On hand / available**: units in the building; units you may sell.
- **Refund / return / chargeback**: you gave money back; goods came back; the bank took the money, with a fee and a deadline.
- **Void / refund**: cancels an authorisation before capture, at no cost; gives captured money back, usually with the fee lost.
- **Customer / user**: who buys, maybe a guest with no login; who signs in, maybe staff.
- **SKU / variant id**: the seller's readable code, which can change; the internal key.
- **Cash on delivery**: the order ships unpaid, and the carrier owes you the money until it remits.

## Shapes

One store has no store key. A chain has `store_id` on orders, stock and prices, and must decide what the stores share: catalogue, customers, stock.
