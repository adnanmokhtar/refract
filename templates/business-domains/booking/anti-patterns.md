# Booking: anti-patterns

## Double booking

- Holds kept only in memory or only in the browser.
- Place 21 in a class of 20.
- The calendar pulled every 15 minutes, trusted as now.

## Time

- The zone guessed from the network address.
- A calendar file without zone rules.
- Hours edited, and existing bookings left outside them unseen.
- "24 hours before" counted across a clock change.

## Messages

- Queued before the booking was saved. "Sent" although the provider refused it.
- "Your fertility appointment" on a lock screen, in a mail subject or a web address.

## Fees

- No-show set at five minutes past, by the system.
- A card hold of seven days for a visit in three weeks.

## Lists and series

- Endless series saved as endless rows.
- Series cancelled, its reminders alive.
- A package that expires with bookings still ahead.

## People and diary

- The same client four times, so no-shows never add up.
- Two family members, one phone number, one record.
- "First available" always gives the same person.
- No record of who marked the no-show.
