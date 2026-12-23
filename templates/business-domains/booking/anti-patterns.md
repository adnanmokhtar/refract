# Booking: anti-patterns

What an ordinary code review does not see.

## Double booking

- "Is it free?" then "save": two people pass.
- Holds kept only in memory or only in the browser.
- Person checked, room not.
- Place 21 in a class of 20.
- Payment succeeds after the hold ran out.
- Moving frees the old slot first, then fails.
- The desk's drag and drop skips the check the web has.
- The calendar pulled every 15 minutes, trusted as now.

## Time

- Local time stored with no zone.
- A series stored as fixed UTC: off by an hour after the clock change.
- The zone guessed from the network address.
- `date = today`, so a booking over midnight disappears.
- A calendar file without zone rules.
- Hours edited, and existing bookings left outside them unseen.
- "24 hours before" counted across a clock change.

## Messages

- "See you tomorrow" after a cancel.
- A reminder with the old time after a move.
- Every server sends it.
- Queued before the booking was saved.
- "Sent" although the provider refused it.
- "Your fertility appointment" on a lock screen, in a mail subject or a web address.
- A cancel link that ends before the visit, or that can be guessed.
- Mail scanners open links: a cancel must need a press.

## Fees

- The policy as it is today applied to a booking from last month.
- Fee charged when the business closed.
- No-show set at five minutes past, by the system.
- Card hold of seven days for a visit in three weeks.
- Refund made at the bank's site only.

## Lists and series

- An offer with no end.
- The free slot sold on the web while the list is being asked.
- Offers sent at 3 in the morning.
- Endless series saved as endless rows.
- Changing one week changes all, or none.
- Series cancelled, its reminders alive.
- A package that expires with bookings still ahead.

## People

- The same client four times, so no-shows never add up.
- A blocked client books online.
- Staff leaves; their bookings remain with nobody.
- "Walk-in 3" as a name.
- Two family members, one phone number, one record.

## Diary

- Shows a booking half a minute late.
- Service length changed, old bookings now overlap.
- An outside link that broke in March, noticed in May.
- "First available" always gives the same person.
- No record of who marked the no-show.
