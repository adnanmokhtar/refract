# Booking: core flows

## Find a time

Service, maybe a person, dates → free times.

- Take away existing bookings, holds, gaps, exceptions, outside calendar events, travel between places.
- All needed resources must be free at the same time.
- Lead time and how far ahead are checked on the server too.
- A list may be a few seconds old. **The booking step decides.**

## Book

Choose → hold → details → pay if asked → confirm.

- **The database refuses overlaps** (except one marked deliberate), not a check in code. In Postgres: an exclusion constraint on resource and time range.
- A class counts places in the same step that takes one.
- A hold ends by the server's clock. Payment that arrives after it ended: book if still free, else refund by itself and say so.
- Show price, deposit, fees and deadline before the button.
- Double click: one booking.

## Remind

Usually a day and a few hours before, not at night.

- Just before sending, check that the booking still stands and the time is the same.
- Each reminder goes once, whatever runs twice.
- Every reminder has a link to move or cancel. An empty chair costs more than a cancellation.
- Health bookings: no treatment name.

## Cancel

Link that cannot be guessed → what it costs **now** → confirm → refund less fee → slot free → waiting list.

- The policy is the one shown when booking.
- By the business: full refund, first choice of a new time.
- Paid with a package: the visit goes back, or does not, by the rule.

## Move

New slot first, then release the old, as one step. If the new one is gone, nothing has changed. Deposit and history move along. Limit how often and how late, or moving becomes a free late cancel.

## No-show

Wait some minutes, then **a person marks it**, or the system after the end. It can be undone. The fee needs consent given at booking.

## Waiting list

Place free → offered to one, with a deadline → next. Keep it closed to others meanwhile, or offer to all and say "first wins".

## Series

One date or "this and later ones": ask. Changing one makes an exception. Prepare a few months ahead, not for ever. Tell the client which dates clash.

## Provider is ill

List of the day → move, replace or cancel in one go → messages → refunds. Rare, and the day everybody remembers.

## Outside calendar

Their events block time here (every date of a repeating one); ours appear there. Ours do not come back as theirs. If an event lands on a booking, **the booking stands** and someone is asked. A broken link raises an alarm.

## Cannot be undone

Time that passed · a message sent · a fee for a card since removed.

## Must be safe to repeat

Hold · book · pay · cancel · move · remind · offer · calendar sync.
