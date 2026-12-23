# Logistics: core flows

## Quote

Addresses, sizes, weight → check → ask each carrier → add own margin → show with an end time.

- Size is required. Show actual, dimensional and billed weight.
- Use the sender's own contract prices. Keep the carrier's currency with the amount.
- Show every surcharge: home address, fuel, season, remote area, oversize.
- Delivery date counts cut-off time, weekends and holidays of **both** ends.
- One slow carrier does not hold up the rest.

## Buy the label

- **One purchase per shipment, a label per parcel, whatever is retried.** Send the carrier an idempotency key; if it has none, ask before buying again.
- Keep the label file. Reprint is free, buying again is not.
- Scan the parcel against its label at packing.
- Unused labels are voided before the carrier's window closes, and the credit is checked.

## Hand over

Pack → pickup or drop-off → manifest closed → first scan. No scan a day after hand-over: ask.

## Track

Event arrives (webhook or poll) → check the signature → drop repeats → store raw → translate to your own status → work out the shipment's state from **all** events → tell the customer if it matters.

- Events come twice, late and out of order. A late "in transit" does not undo "delivered".
- "Delivered" may still be corrected by the carrier: allow it, visibly.
- Unknown codes go to a list, not to an error.
- Silence is an event: flag after about 5 days at home, 14 abroad.

## Own fleet

Plan → assign → vehicle check → drive → arrive → deliver with proof, or fail with a reason → bring back what is left → count parcels and cash.

- Time windows, load, driver hours and cold or dangerous goods limit a route.
- The app works without signal and sends later, once.
- Location is taken on duty only.
- **Everything loaded is delivered or back at the depot.** The day does not close otherwise.

## Failed and returned

Tell the receiver the same day and let them choose a new day, place or neighbour. After the last try the parcel goes back: a new trip, with a cost someone was told about. It is stock again only when received and checked.

## Cash on delivery

Collected → handed in → matched per parcel → paid to the sender less fees. A refused parcel collects nothing and still costs.

## Bill and claim

Match each carrier bill line to a parcel. Query differences before the deadline. File claims with photos and value within the window, often 60 days or fewer.

## Cannot be undone

A parcel on a truck · a label after the void window · a filed declaration · a wrong delivery · a missed claim date.

## Must be safe to repeat

Buy · void · book pickup · every event · proof upload · cash hand-in · customer messages.
