# Marketplace: anti-patterns

What an ordinary code review does not see.

## Splitting

- One order with a list of sellers, or a split made later at shipping. Refund, cancel and payout then have nothing to stand on.
- Cancelling one seller's part cancels all.
- Shipping worked out per seller after payment.
- A basket discount or shipping fee not shared among suborders to the last cent.

## Commission and ledger

- Commission computed on reading, so a new rate rewrites old orders.
- A balance column that is added to, with no entries behind it.
- Two rounding rules: the buyer's receipt and the seller's statement disagree.
- Gross value reported as revenue.
- A refund that reverses the full amount from the seller and keeps the commission, or the reverse, with no rule. One made in the provider's dashboard that never reaches the ledger.
- Tax collected for the state counted as the seller's money.
- The exchange rate taken at payout, so earnings move every day.

## Payouts

- The run started twice, or on two servers.
- "Sent" recorded as "paid". Banks return money days later.
- Cents sent where the bank wants units.
- Paid before the return window ended, during a dispute, or to a seller whose papers expired.
- Failed payouts retried for ever in silence.
- A bank account changed by a stolen login, paid the same day.
- A negative balance nobody told the seller about.

## Trust

- Checked once at joining, never again.
- Approved, then edited: the cookbook becomes a watch.
- A trusted seller who goes quiet and returns with fakes: trust needs an end date.
- A suspended seller who opens a second account with the same bank or phone.
- Seller and buyer the same person: false reviews, cash-out on stolen cards.
- Word filters alone.
- Suspension by a score with no reason and no appeal.

## Disputes

- The internal case and the bank's chargeback both refund.
- Deciding for the buyer by default because it is quick.
- A decision with no reason or evidence kept.
- Reviews of an order that is still in dispute.

## Leaks

- Seller A guesses an id and reads B's order, price or buyer.
- Buyer phone and email in the seller's view, so the next sale leaves the platform.
- Totals or ranks that reveal a rival's sales.
- Exports with every seller in them.

## Buyer's view

- Three parcels presented as one delivery.
- A coupon that does not say whose goods it covers.
- "We protect you" with no terms.
