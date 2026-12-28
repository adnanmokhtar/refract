# Logistics: anti-patterns

## Addresses

- One cleaned form sent to all carriers: valid for one, refused by another.
- Real addresses refused by a validator: new streets, villages. Warn, do not block.
- The country silently set to yours; a map guess taken as exact.
- Flat number lost or printed as a house number.
- A parcel firm chosen for a PO box.

## Labels and price

- A timeout, a retry, two labels paid.
- An old label on a new box.
- The divisor or surcharge table fixed in code.
- List prices shown to a sender with a contract; one carrier account for all senders.
- Next-day sold to a place it does not reach.

## Events

- The last event received taken as the truth; status that jumps back and forth, each with a message.
- Unsigned webhooks: anyone may write "delivered".
- Asking for every old parcel every minute until the carrier blocks you.
- A reused tracking number matched to last year's parcel.
- One of three boxes delivered, the order marked done, the seller paid.

## Fleet

- Driver hours as a hint, not a stop.
- "Delivered" pressed at the depot. Compare place and time.
- The driver's own number shown to receivers.
- Dangerous goods that react with each other in one van.
- A broken van and no way to move its stops.

## Borders

- A false low value: fraud, also when the customer asks for it. So is an order split into small parcels to escape duty.
- "All included" promised and duty asked at the door: refused, and you pay both ways.
- Origin taken from where it was sent, not where it was made.
- Names screened once and never again.

## Money and scale

- Carrier corrections of 0.50 on ten thousand parcels, unseen.
- Refund paid, claim forgotten. Insurance charged, no cover recorded.
- Return cost told after the return.
- One slow customer webhook holds up everyone's.
- Address checks bought live on the busiest day, with no fallback.
