# Logistics: core flows

## Quote

- Size is required; show actual, dimensional and billed weight, and every surcharge: home address, fuel, season, remote area, oversize.
- Use the sender's contract prices; keep the carrier's currency with the amount.
- The date counts cut-off time, weekends and holidays of **both** ends.
- One slow carrier does not hold up the rest.

## Label

- **One purchase per shipment, a label per parcel, whatever is retried.** Send the carrier an idempotency key; if it has none, ask before buying again.
- Keep the file: reprint is free, buying again is not. Scan the parcel against its label at packing.
- Unused labels are voided before the window closes, and the credit is checked.

## Track

Check the signature → drop repeats → store raw → translate to your own status → work out the shipment from **all** its events.

- A late "in transit" does not undo "delivered". The carrier may correct "delivered": allow it, visibly.
- Unknown codes go to a list, not to an error.
- Silence is an event: no scan a day after hand-over, about 5 days at home, 14 abroad.

## Own fleet

- Windows, load, driver hours, cold or dangerous goods limit a route; a vehicle check comes before it.
- The app works without signal and sends later, once. Location on duty only.
- **Everything loaded is delivered or back at the depot, and the cash counted per parcel.** The day does not close otherwise.

## Failed and returned

Tell the receiver the same day; offer a new day, place or neighbour. After the last try the parcel goes back: a new trip, with a cost someone was told about. It is stock again only when received and checked. A refused cash parcel collects nothing and still costs.

## Bill and claim

Match each carrier bill line to a parcel; query before the deadline. Claims with photos and value, often within 60 days or fewer.

**Cannot be undone:** a label after the void window · a filed declaration · a wrong delivery · a missed claim date.
**Safe to repeat:** buy · void · pickup · every event · proof upload · cash hand-in · messages.
