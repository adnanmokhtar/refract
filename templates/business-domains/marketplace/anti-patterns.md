# Marketplace: anti-patterns

## Splitting

- One order with a list of sellers, or a split made later at shipping. Refund, cancel and payout then have nothing to stand on.
- Shipping worked out per seller after payment.
- A basket discount or shipping fee not shared among suborders to the last cent.

## Commission and ledger

- Commission computed on reading, so a new rate rewrites old orders.
- A balance column that is added to, with no entries behind it.
- Two rounding rules: the buyer's receipt and the seller's statement disagree.
- A refund that reverses the full amount from the seller and keeps the commission, or the reverse, with no rule. One made in the provider's dashboard that never reaches the ledger.
- Tax collected for the state counted as the seller's money.
- The exchange rate taken at payout, so earnings move every day.

## Payouts

- "Sent" recorded as "paid". Banks return money days later.
- Cents sent where the bank wants units.
- Paid during a dispute, or to a seller whose papers expired.
- Failed payouts retried for ever in silence.
- A negative balance nobody told the seller about.

## Trust

- Approved, then edited: the cookbook becomes a watch.
- A trusted seller who goes quiet and returns with fakes: trust needs an end date.
- A suspended seller who opens a second account with the same bank or phone.
- Seller and buyer the same person: false reviews, cash-out on stolen cards.
- Suspension by a score with no reason and no appeal.

## Disputes

- The internal case and the bank's chargeback both refund.
- Deciding for the buyer by default because it is quick.
- Reviews of an order that is still in dispute.

## Leaks and the buyer's view

- Buyer phone and email in the seller's view, so the next sale leaves the platform.
- Totals or ranks that reveal a rival's sales; exports with every seller in them.
- Three parcels presented as one delivery.
- "We protect you" with no terms.
