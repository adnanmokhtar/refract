# Restaurant POS: glossary

Take an order at a table or counter, cook it in the right order, collect the money, close the day.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Ticket** (check, bill) | the one truth. Kitchen screen, receipt and drawer only show it | open, sent, part paid, closed, voided |
| **Line** | dish, quantity, seat, course, choices, note, price at that moment | new, fired, cooking, ready, served; voided, comped |
| **Table** | | free, held, seated, bill asked, paid, dirty |
| **Station** | where it is made: grill, cold, bar. One main station per dish | |
| **Course** | when it is made: starter, main, dessert | waiting, fired |
| **Modifier group** | a set of choices with a minimum and maximum; each may change the price | |
| **86** | "we ran out tonight". Must reach every way to order | on, cleared |
| **Payment** | several per ticket, in several kinds | authorised, captured, settled; voided, refunded |
| **Split** | a part of the ticket with its own payment | open, paid |
| **Shift** | one person's session: tables, cash, tips | open, on break, closed |
| **Cash drawer** | an opening float, counted at close, over or short | open, counted, closed |
| **Reservation** | | booked, confirmed, seated, no-show, cancelled |
| **Day close (Z)** | the locked total of a business day | open, closed for ever |

## Do not confuse

- **Fire / send / bump**: start cooking now; hand the order over; the cook marks it done.
- **Void / comp / discount / refund**: removed before payment; made and given free; sold for less; paid and returned. Each means something else for stock and theft.
- **Tip / service charge**: the guest's choice, the staff's money; set by the house and its income, except where law gives it to staff (UK). Tax and pay differ.
- **Modifier / note**: structured, may cost money; free text, never does. **An allergy is neither**: it is its own flag.
- **Business day / date**: a sale at 01:30 belongs to yesterday.
- **X report / Z report**: a look at any time; the close, once.
- **Net / gross sales**: less voids, comps, discounts, tax; before them.
- **Covers / tickets**: guests; bills. Average spend is per cover.
- **Reprint / receipt**: a marked copy; the original. Two unmarked originals look like fraud.
- **Authorised / captured**: a bar tab holds the card; the money moves at close, tip included.

## Shapes

One restaurant · a chain with one menu and local prices · an owner with several brands · a kitchen with delivery only. Location and brand belong on every ticket, price and report.

**Many devices share a ticket**: waiter tablet, kitchen screen, printer, drawer, card reader. All must keep working on the local network when the internet is down.
