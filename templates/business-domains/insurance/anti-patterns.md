# Insurance: anti-patterns

What an ordinary code review does not see.

## Time and versions

- One policy row that is changed in place.
- Cover worked out from today's state for a loss last month.
- Date without hour: does the policy end at the start or the end of that day?
- A gap of a minute between old and new year.
- Two changes entered in the wrong order; the later one wins all.
- Back-dated change accepted after the loss.
- Text of the form replaced; old policies now show the new one.
- Price cannot be repeated: table or answers not kept.

## Money

- Whole premium taken as income on day one.
- Refund by days when the first instalment was more, or a fee is due.
- Rounded per month: twelve do not make the year.
- Lapsed on the first failed card.
- Payment arrives after lapse and is taken; the customer thinks they are covered. **Taking the money may restore cover.**
- Commission on money returned.
- Tax by the customer's address, not by where the risk is.

## Limits

- Own share taken before the limit, or after: the text decides.
- Yearly limit checked against this claim alone.
- Two handlers pay from one limit at once.
- Sub-limit forgotten.
- Own share charged twice for one event.
- Costs of defence inside or outside the limit.

## Claims

- Report accepted on Saturday, seen on Tuesday, clock ran.
- Reserve changed by a script.
- Reserve at a set sum for all, never looked at again.
- "Not covered", with no clause.
- Same invoice paid twice, to garage and customer.
- Payee changed by an email from "the garage".
- Closed to make the figures nice, reopened next month.
- Photos with place and time stripped: proof gone.
- Late reports after the end of the policy refused by the form.

## People

- Beneficiary shares that add up to 90, or the first already dead and the second in line ignored.
- Ex-partner still named.
- Death reported by a relative who cannot sign in.
- Notes with opinions on the customer.

## Decisions

- Nobody can say why it was refused.
- A score from a supplier with no explanation.
- Rule changed on Tuesday, no list of whom it hit.
- A test with two prices, unfiled.

## Notices and storms

- Notice by email where paper is required.
- Sent, but no proof.
- System slows on the one day it matters.
- Policies sold while the storm is on the map.
