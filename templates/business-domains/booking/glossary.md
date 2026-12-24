# Booking: glossary

Reserve a person, a room or a place in a class for a set time. If the seats are identical and there is no provider, it is ticketing. If someone comes now, it is `on-demand`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Provider / resource** | what is booked: person, room, chair, device. One service may need several at once | active, inactive |
| **Service** | length, price, gap before and after, deposit | |
| **Working hours** | wall-clock hours at the **place**, by weekday | |
| **Exception** | holiday, sick day, extra opening. Wins over hours | |
| **Slot** | worked out, not stored: hours less exceptions, bookings, gaps, holds | |
| **Hold** | keeps a slot during checkout, 5 to 15 minutes | held, turned into a booking, expired |
| **Booking** | the promise | pending, confirmed, arrived, completed; cancelled, moved, no-show |
| **Series** | a repeating rule plus its exceptions | active, ended |
| **Class** | one time, many people, each with their own record | open, full, run, cancelled |
| **Policy** | notice, fees, deposit. The booking keeps **the version it was made under** | |
| **Waiting list entry** | | waiting, offered until a time, taken, passed |
| **Package / membership** | prepaid visits with an end date | active, used up, expired |
| **Outside calendar** | the provider's own Google or Outlook | linked, broken |

## Do not confuse

- **Availability / slot / booking**: the rule; one free time; a promise.
- **Hold / pending booking**: seconds of courtesy; waiting for someone to accept.
- **Capacity / number of resources**: one class for 20; five chairs for one each.
- **Lead time / cut-off**: how early you must book; how late you may cancel free.
- **Late cancel / no-show / cancelled by the business**: three rules. The last always pays the customer back.
- **Move / cancel and rebook**: keeps history and deposit; loses both.
- **Deposit / prepayment / card on file**: part paid; all paid; a promise you may fail to charge.
- **Service length / blocked time**: 60 minutes for the client, 75 for the provider.
- **Series / class course**: same client every week; same group.

## Time

The largest source of faults.

- Store the instant in UTC **and** the zone name of the place.
- Hours and series follow the wall clock at the place: 9:00 stays 9:00 when clocks change. **Future bookings must be worked out again if a country changes its rules.**
- For visits in person show the place's time. For calls show the customer's, and name the zone.
- One hour does not exist in spring and comes twice in autumn.
- A booking may cross midnight: search by overlap, not by date.

## Shapes

One business · a chain · a tool for many businesses · a marketplace where clients search across them. In a marketplace the client belongs to both sides: decide who may contact them.
