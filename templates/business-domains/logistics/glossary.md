# Logistics: glossary

Move parcels or freight between addresses, by outside carriers or an own fleet, and prove it. Only the end of a shop order: `ecommerce`. A rider matched within minutes: `on-demand`.

## Entities

| Entity | What gets missed |
|---|---|
| **Shipment** | the promise; has one or more parcels. Ends delivered, returned, lost or damaged |
| **Parcel** | own size, weight, tracking number **and status** |
| **Address** | keep what was typed **and** what each carrier accepts; state: typed, checked, overridden |
| **Rate** | has an end time |
| **Label** | paid paper: bought, printed, used, voided. Can be voided only for a while |
| **Tracking event** | only added, never edited |
| **Manifest** | the list handed over at day end; closed is closed |
| **Attempt** | one try at a door, with a reason |
| **Cash on delivery** | the sender's money in a driver's hand: collected, handed in, paid out |
| **Claim** | loss or damage, with a deadline |

## Do not confuse

- **Shipment / parcel**: two of three boxes delivered is not "delivered".
- **Quote / charge**: what you showed; what the carrier bills weeks later after weighing.
- **Actual / dimensional weight**: the scale; volume over the carrier's divisor. The larger is billed. US pallet freight goes by class.
- **Tracking / master number**: one parcel; a group. **Tracking numbers are reused after months.**
- **Event time / received time**: order by the first.
- **Void asked / credit received**: the second may never come.
- **Return to sender / customer return**: never delivered; delivered and sent back.
- **DDP / DAP**: sender pays duty; receiver pays at the door (DDU is DAP's old name).
- **Declared value / insurance**: a customs number; a cover that was bought.
- **Broker / carrier / forwarder**: arranges; moves; combines loads. Liability differs.

With many senders, **carrier accounts and rates belong to one sender** and never show to another.
