# Logistics: glossary

Move parcels or freight from one address to another, by outside carriers or an own fleet, and prove it. If the parcel is only the end of a shop order, it is `ecommerce`. If a rider is matched within minutes, it is `on-demand`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Shipment** | the promise: from, to, by when. Has one or more parcels | created, label bought, in transit, out for delivery, delivered; exception, returning, returned, lost, damaged |
| **Parcel** | a real box with its own size, weight and tracking number | as the shipment, but each on its own |
| **Address** | what the customer typed **and** what each carrier accepts | typed, checked, overridden |
| **Carrier / service** | the company; its speed level | active, suspended |
| **Rate** | a price with an end time | quoted, chosen, expired |
| **Label** | paid paper. Can be cancelled only for a while | bought, printed, used, voided |
| **Tracking event** | one scan. Only added, never edited | |
| **Pickup** | | asked, confirmed, done, missed |
| **Manifest** | the list handed over at day end | open, closed, handed over |
| **Route / stop** | own fleet: a driver's ordered stops with time windows | planned, active, done; stop: arrived, done, failed, skipped |
| **Attempt** | one try at a door, with a reason if it failed | |
| **Proof of delivery** | photo, signature or code, with time and place | |
| **Cash on delivery** | money a driver holds for the sender | collected, handed in, paid out |
| **Customs declaration** | goods code, origin, value, who pays | draft, sent, held, cleared |
| **Claim** | loss or damage, with a deadline | filed, in review, paid, refused |

## Do not confuse

- **Shipment / parcel**: two of three boxes delivered is not "delivered".
- **Quote / charge**: what you showed; what the carrier bills weeks later after weighing.
- **Actual / dimensional weight**: the scale; volume divided by the carrier's divisor. The larger is billed. US pallet freight goes by class.
- **Tracking number / your reference / master number**: one parcel; your order; a group of parcels. Tracking numbers are reused after months.
- **Event time / received time**: when it was scanned; when you heard. Order by the first.
- **Void / refund of a label**: asked; money back. The second may never come.
- **Return to sender / customer return**: never delivered; delivered and sent back.
- **DDP / DAP**: sender pays duty; receiver pays at the door. (DDU is the old name for DAP.)
- **Declared value / insurance**: a customs or liability number; a cover that was bought.
- **Failed attempt / failed delivery**: tries again; goes back.
- **Broker / carrier / forwarder**: arranges; moves; combines loads. Liability differs.

## Shapes

One sender's own tool · a platform for many senders · a warehouse firm with many clients · a fleet delivering for others · freight planning. With many senders, **carrier accounts and rates belong to one sender** and must never show to another.
