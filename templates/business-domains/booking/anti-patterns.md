# Booking: anti-patterns

## Double booking

- Holds kept only in memory or only in the browser.
- Place 21 in a class of 20.
- Moving frees the old slot first, then fails.
- The calendar pulled every 15 minutes, trusted as now.

## Time

- A series stored as fixed UTC: off by an hour after the clock change.
- The zone guessed from the network address.
- `date = today`, so a booking over midnight disappears.
- A calendar file without zone rules.
- Hours edited, and existing bookings left outside them unseen.
- "24 hours before" counted across a clock change.

## Messages

- "See you tomorrow" after a cancel; the old time after a move.
- Queued before the booking was saved. "Sent" although the provider refused it.
- "Your fertility appointment" on a lock screen, in a mail subject or a web address.
- A cancel link that ends before the visit.

## Fees

- Today's policy applied to a booking from last month.
- No-show set at five minutes past, by the system.
- A card hold of seven days for a visit in three weeks.

## Lists and series

- An offer with no end, or sent at 3 in the morning.
- The free slot sold on the web while the list is being asked.
- Endless series saved as endless rows.
- Series cancelled, its reminders alive.
- A package that expires with bookings still ahead.

## People and diary

- The same client four times, so no-shows never add up.
- Two family members, one phone number, one record.
- An outside link that broke in March, noticed in May.
- "First available" always gives the same person.
- No record of who marked the no-show.
