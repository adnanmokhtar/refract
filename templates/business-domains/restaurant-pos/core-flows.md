# Restaurant POS: core flows

## Service

Seat → order → fire → cook → serve → bill → pay → clear.

- **One press or three fires once.** The waiter sees "sent" at once.
- A send reaches all stations or none.
- Every line has a seat number, even if nobody splits.
- Courses wait: starters fire, mains are held until called. Drinks go straight away.
- If a dish runs out between choosing and sending, the send says which line.

## Change after firing

Not fired: edit freely. Fired: the kitchen must **accept** the change. Already cooked: serve it, or void with approval and fire a new one. Never a silent edit.

## Void and comp

Before firing: a reason. After firing: a reason **and** a manager who is not the same person. Cooked food stays counted as used.

## Split and pay

By seat, by item, evenly, by amount.

- The parts add up to the bill. One part takes the odd cent, always the same one.
- Each line sits in exactly one part.
- A service charge is taken once.
- Two readers on one ticket: the first reserves the amount left.
- The tip is worked out on one stated base, the same on screen, reader and receipt.

**Card with a later tip or bar tab**: authorise → add tip → capture at close. The hold runs out after days, and an uncaptured one is lost money. Raise the hold as the tab grows.

## Close the day

No open tickets (or a manager's recorded exception) → capture all → count drawers → tips declared and shared → Z report → locked. Later corrections are new entries **today**, never changes to a closed day. The close follows the restaurant's local time.

## Refund

After payment only, by a manager, to the same method, against the same ticket. Stock does not come back. A paid ticket is never reopened: a new one refers to it.

## Orders from outside

Website, table code and delivery apps make the same ticket with a **channel**.

- Unpaid table-code orders and paid app orders follow different rules.
- Accept or refuse within the app's time; pausing must reach every app.
- An app's cancellation must reach the kitchen screen.
- The app pays weekly, less its commission: match by order. Its tip is the courier's.

## No internet

Ordering, kitchen and cash go on locally. Cards go on only if the reader supports offline payments, with a limit: some will be refused later. Everything syncs once, in order, on return.

## Cannot be undone

Cooked food · a closed day · a fiscal receipt already registered (only a counter-receipt) · a captured tip · cash that left the drawer.

## Must be safe to repeat

Send · pay · void · comp · bump · close shift · close day · orders from apps.
