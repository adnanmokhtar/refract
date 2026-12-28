# Booking: core flows

## Find a time

- Take away bookings, holds, gaps, exceptions, outside calendar events, travel between places. All needed resources must be free at once.
- Lead time and how far ahead are checked on the server too.
- The list may be stale. **The booking step decides.**

## Book

- **The database refuses overlaps** (except one marked deliberate): in Postgres an exclusion constraint on resource and time range. The desk's drag and drop goes through it too.
- A class counts places in the same step that takes one.
- Payment that arrives after the hold ended: book if still free, else refund by itself and say so.
- Price, deposit, fees and deadline stand before the button.

## Remind

- Just before sending, check that the booking still stands and the time is the same.
- Every reminder has a link to move or cancel. An empty chair costs more than a cancellation.
- Health bookings: no treatment name. Not at night.

## Cancel

- The link cannot be guessed, works until the visit, and needs a press: mail scanners open links.
- The policy is the one shown when booking; show what it costs **now**.
- By the business: full refund, first choice of a new time.
- Paid with a package: the visit goes back, or does not, by the rule.

## Move

New slot first, then release the old, as one step. Deposit and history move along. Limit how often and how late, or moving becomes a free late cancel.

## No-show

**A person marks it**, or the system after the end. It can be undone. The fee needs consent given at booking.

## Waiting list

One is offered, with a deadline → next. Keep the slot closed to others meanwhile, or offer to all and say "first wins".

## Series

One date or "this and later ones": ask. Prepare a few months ahead, not for ever. Tell the client which dates clash.

## Provider is ill

List of the day → move, replace or cancel in one go → messages → refunds. Rare, and the day everybody remembers.

## Outside calendar

Their events block time here (every date of a repeating one); ours appear there and do not come back as theirs. If an event lands on a booking, **the booking stands** and someone is asked. A broken link raises an alarm.

**Cannot be undone:** time that passed · a message sent · a fee for a card since removed.
**Safe to repeat:** hold · book · pay · cancel · move · remind · offer · calendar sync.
