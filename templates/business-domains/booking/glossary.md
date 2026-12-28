# Booking: glossary

Reserve a person, a room or a place in a class for a set time. Identical seats and no provider: ticketing. Someone comes now: `on-demand`.

## Entities

| Entity | What gets missed |
|---|---|
| **Resource** | person, room, chair, device; one service may need several at once |
| **Service** | length, price, gap before and after, deposit |
| **Working hours** | wall-clock hours at the **place**; exceptions (holiday, sick day, extra opening) win over them |
| **Slot** | worked out, not stored |
| **Hold** | keeps a slot during checkout, 5 to 15 minutes: held, turned into a booking, expired |
| **Booking** | pending, confirmed, arrived, completed; cancelled, moved, no-show |
| **Series** | a repeating rule plus its exceptions |
| **Policy** | notice, fees, deposit. The booking keeps **the version it was made under** |
| **Waiting list entry** | waiting, offered until a time, taken, passed |
| **Package** | prepaid visits with an end date |
| **Outside calendar** | linked or **broken** |

## Do not confuse

- **Capacity / number of resources**: one class for 20; five chairs for one each.
- **Lead time / cut-off**: how early you must book; how late you may cancel free.
- **Late cancel / no-show / cancelled by the business**: three rules. The last always pays the customer back.
- **Move / cancel and rebook**: keeps history and deposit; loses both.
- **Deposit / prepayment / card on file**: part paid; all paid; a promise you may fail to charge.
- **Service length / blocked time**: 60 minutes for the client, 75 for the provider.
- **Series / class course**: same client every week; same group.

## Time

The largest source of faults.

- Store the instant in UTC **and** the zone name of the place. Hours and series follow the wall clock there; **future bookings are worked out again if a country changes its rules.**
- Visits in person show the place's time. Calls show the customer's, and name the zone.
- One hour does not exist in spring and comes twice in autumn.
- A booking may cross midnight: search by overlap, not by date.

In a marketplace the client belongs to both sides: decide who may contact them.
