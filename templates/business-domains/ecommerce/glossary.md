# Ecommerce: glossary

One seller, its own stock, the public buys. Many sellers with payouts is `marketplace`.

## Entities

| Entity | What gets missed |
|---|---|
| **Variant** | what is sold, priced and stocked; the product is only its page |
| **Inventory** | per variant **per location**; available = on hand minus reserved; moved by events, never typed over |
| **Cart** | its prices are current, not promised |
| **Order** | copies price, tax, address and discount at the moment of buying |
| **Payment** | authorised is a promise, captured is money: pending, authorised, captured, settled; voided, refunded, failed |
| **Shipment** | several per order; may end as returned to sender |
| **Return** | goods come back: requested, approved, received, inspected, accepted or refused |
| **Refund** | money goes back; partial, repeated, up to what was captured |

Order, payment and shipment each have **their own** status. One field for all three cannot say "paid, half shipped, partly refunded".

## Do not confuse

- **Promotion / coupon / discount**: the rule; a code that triggers it; what it took off.
- **Refund / return / chargeback**: you gave money back; goods came back; the bank took the money, with a fee and a deadline.
- **Void / refund**: before capture, at no cost; after it, usually with the payment fee lost.
- **Customer / user**: who buys, maybe a guest; who signs in, maybe staff.
- **SKU / variant id**: the seller's code, which changes; the internal key.
- **Cash on delivery**: ships unpaid; then the **carrier** owes you the money until it remits.

A chain puts `store_id` on orders, stock and prices, and decides what stores share: catalogue, customers, stock.
