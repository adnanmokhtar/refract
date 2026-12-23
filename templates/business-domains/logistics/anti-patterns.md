# Logistics: anti-patterns

What an ordinary code review does not see.

## Addresses

- One cleaned form sent to all carriers: valid for one, refused by another.
- Real addresses refused by a validator: new streets, villages. Warn, do not block.
- The country silently set to yours.
- Flat number lost or printed as a house number.
- State or region as free text.
- A map guess taken as exact.
- A parcel firm chosen for a PO box.

## Labels and price

- A timeout, a retry, two labels paid.
- Label not stored, so a reprint costs again.
- Voids asked for and credits never checked.
- An old label on a new box.
- The divisor or surcharge table fixed in code.
- List prices shown to a sender with a contract.
- One carrier account for all senders.
- Next-day sold to a place it does not reach.

## Events

- The same scan sends three messages.
- The last event received taken as the truth.
- Status that jumps back and forth, each with a message.
- Carrier codes shown to people.
- Unsigned webhooks: anyone may write "delivered".
- Asking for every old parcel every minute until the carrier blocks you.
- A reused tracking number matched to last year's parcel.
- One of three boxes delivered, the order marked done, the seller paid.

## Fleet

- Position recorded after work.
- Driver hours as a hint, not a stop.
- A route that starts without a vehicle check.
- "Delivered" pressed at the depot. Compare place and time.
- Photos with faces, children and number plates kept for ever.
- The driver's own number shown to receivers.
- Dangerous goods that react with each other in one van.
- Cash counted by total, not by parcel.
- A broken van and no way to move its stops.

## Borders

- "Goods" as a description; no code; a false low value. The last is fraud, also when the customer asks for it.
- An order split into small parcels to escape duty.
- "All included" promised and duty asked at the door: refused, and you pay both ways.
- Origin taken from where it was sent, not where it was made.
- Names screened once and never again.

## Money

- Carrier corrections of 0.50 on ten thousand parcels, unseen.
- Refund paid, claim forgotten.
- Insurance charged and no cover recorded.
- Return cost told after the return.

## Scale

- All events for ever in one table.
- One slow customer webhook holds up everyone's.
- Address checks bought live on the busiest day, with no fallback.
