# Ecommerce: who uses it and what they need

| Who | Their work | What fails them | They decide by |
|---|---|---|---|
| **Shopper** | find, judge, pay, wait, maybe return | late surprise costs, no delivery date, no tracking, no person to ask | total price, arrival date, return terms |
| **Owner** | checks the numbers daily | sales that ignore refunds, fees and shipping | margin, cash in the bank, repeat buyers |
| **Marketing** | campaigns, coupons, carts left behind | cannot see which campaign sold | cost per order, coupon cost, conversion |
| **Support** | the heaviest user: finds an order by any detail, refunds, changes an address | five screens for one caller, no history | open tickets, time to answer |
| **Warehouse** | picks, packs, labels, on a scanner or tablet | one order at a time, small buttons, stock that is not there | orders out today, picking errors |
| **Stock manager** | receives, counts, transfers, reorders | numbers that drift with no reason recorded | days of cover, stockouts, dead stock |
| **Accountant** | closes the month, files tax | reports that change afterwards, payouts with no order list | sales less refunds, tax due, unmatched payments |
| **Administrator** | users, roles, integrations | everyone is an admin | who can refund, who did |

## Outside the shop

- **Carrier**: takes shipments, sends events late, twice or never. May hold your cash-on-delivery money and pay it in batches, less fees.
- **Payment provider**: pays out net, days later, in a batch. The bank line never equals one order.
- **Supplier**: sends stock against a purchase order, often short or late.
- **Tax authority**: wants documents in its format, on its schedule.

## Permissions that matter

- Refund up to a limit; above it a second person.
- See cost and margin: not everyone.
- Change price or stock: recorded with the reason.
- Export customers: few people, recorded.
- The warehouse changes shipping status, never money.

## When two of them disagree

- Marketing wants the coupon on everything, finance needs a floor on margin: the rule sits in the discount engine.
- Support wants to edit a paid order, finance needs it frozen: use a refund plus a new order.
- The warehouse wants "delivered" clicked, the shopper has nothing: the carrier's event decides.
