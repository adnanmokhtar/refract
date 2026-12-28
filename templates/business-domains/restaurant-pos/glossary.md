# Restaurant POS: glossary

Take an order at a table or counter, cook it in the right order, collect the money, close the day.

## Entities

| Entity | What gets missed |
|---|---|
| **Ticket** (check, bill) | the one truth; kitchen screen, receipt and drawer only show it. Open, sent, part paid, closed, voided |
| **Line** | dish, seat, course, choices, note, price at that moment: new, fired, cooking, ready, served; voided, comped |
| **Station** | where it is made; one main station per dish |
| **Course** | when it is made: waiting, fired |
| **Modifier group** | a set of choices with a minimum and maximum; each may change the price |
| **86** | "we ran out tonight". Must reach every way to order |
| **Split** | a part of the ticket with its own payment |
| **Shift** | one person's session: tables, cash, tips |
| **Cash drawer** | an opening float, counted at close, over or short |
| **Day close (Z)** | the locked total of a business day, closed for ever |

## Do not confuse

- **Fire / send / bump**: start cooking now; hand the order over; the cook marks it done.
- **Void / comp / discount / refund**: removed before payment; made and given free; sold for less; paid and returned. Each means something else for stock and theft.
- **Tip / service charge**: the guest's choice, the staff's money; set by the house and its income, except where law gives it to staff (UK). Tax and pay differ.
- **Modifier / note**: structured, may cost money; free text, never does. **An allergy is neither**: it is its own flag.
- **Business day / date**: a sale at 01:30 belongs to yesterday.
- **X report / Z report**: a look at any time; the close, once.
- **Covers / tickets**: guests; bills. Average spend is per cover.

## Shapes

One restaurant · a chain with one menu and local prices · an owner with several brands · a kitchen with delivery only. Location and brand belong on every ticket, price and report.

**Many devices share a ticket**: tablet, kitchen screen, printer, drawer, card reader. All must keep working on the local network when the internet is down.
