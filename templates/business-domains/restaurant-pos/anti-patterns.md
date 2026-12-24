# Restaurant POS: anti-patterns

What an ordinary code review does not see, found on a Saturday night or by an inspector.

## Orders and kitchen

- Two taps, two steaks.
- "Peanut allergy" as small text among the notes.
- A change after firing that the cook never saw.
- All courses fired together.
- A dish out in the kitchen and on sale in the app.
- "Run out" still set tomorrow, or cleared while still true.
- A frozen kitchen screen that looks quiet. Show the time of the last update.
- A printer with no paper, and nobody told.
- Two waiters save the same ticket and one round disappears.

## Money

- An extra shown as "+2" and missing from the total.
- 100 split by 3 that adds up to 99.99.
- A line in no split, or in two.
- Tip on the net amount on the reader and on the gross on paper.
- Holds not captured because someone forgot to close.
- A tip added after capture.
- A gift card spent on two tills at once.
- Payment "failed" on a timeout, charged again, and both went through. Ask the reader first.
- Refund at the bank's site only.
- Offline cards accepted without limit.

## Theft hides here

- Cash bills voided after the guest left.
- A manager approving their own.
- Comps written as discounts.
- The same bill reprinted, unmarked, for the next table.
- Drawer opened with no sale.
- Items moved from a paid ticket to an open one.
- One PIN for all.

These need a report **by person**, not only a log.

## Closing

- The day cut at midnight, or at head office's time.
- Closed with card payments still open.
- Yesterday's ticket edited after the close.
- A fiscal error swallowed so that service goes on.

## Staff

- Service charge printed as a tip.
- A tip split nobody can explain.
- Clock-out with open tables.
- Hours corrected with no trace.

## Chains and channels

- Head office's price push erases a local price.
- One tax table for all towns.
- All channels in one number, so the app's commission stays unseen.
- App payouts never matched to orders.

## The place itself

- No plan for no internet.
- Targets too small for wet fingers.
- "Are you sure?" on everything, so nobody reads it.
- Red and green as the only signs.
- An update that restarts the till at 20:00.
