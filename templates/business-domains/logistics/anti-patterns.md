# Logistics: anti-patterns

## Addresses

- One cleaned form sent to all carriers: valid for one, refused by another.
- Real addresses refused by a validator: new streets, villages. Warn, do not block.
- The country silently set to yours; a map guess taken as exact.
- Flat number lost or printed as a house number.
- A parcel firm chosen for a PO box.

## Labels and price

- An old label on a new box.
- The divisor or surcharge table fixed in code.
- Next-day sold to a place it does not reach.

## Events

- Asking for every old parcel every minute until the carrier blocks you.
- A reused tracking number matched to last year's parcel.
- One of three boxes delivered, the order marked done, the seller paid.

## Fleet

- "Delivered" pressed at the depot. Compare place and time.
- The driver's own number shown to receivers.
- Dangerous goods that react with each other in one van.
- A broken van and no way to move its stops.

## Borders

- A false low value: fraud, also when the customer asks for it. So is an order split into small parcels to escape duty.
- "All included" promised and duty asked at the door: refused, and you pay both ways.
- Origin taken from where it was sent, not where it was made.

## Money and scale

- Carrier corrections of 0.50 on ten thousand parcels, unseen.
- Refund paid, claim forgotten. Insurance charged, no cover recorded.
- Return cost told after the return.
- One slow customer webhook holds up everyone's.
- Address checks bought live on the busiest day, with no fallback.
