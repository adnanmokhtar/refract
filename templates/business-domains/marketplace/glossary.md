# Marketplace: glossary

Many independent sellers, one checkout. The operator takes a share and pays the rest out; it does not own the goods. Orders with no seller: `ecommerce`.

## Entities

| Entity | What gets missed |
|---|---|
| **Seller** | identified before it is paid: applied, in review, approved, active, suspended, closed; refused |
| **Verification** | expires and is redone; never a yes/no field |
| **Listing** | one seller's offer. Several may point to one catalogue product |
| **Order** | what the buyer sees: one payment |
| **Suborder** | one seller's part, with its own shipping, status, cancel, refund and payout |
| **Commission** | stored per suborder with the rule that gave it; reversed by a new entry |
| **Seller balance** | pending, available, on hold; moved only by ledger entries |
| **Payout** | scheduled, in transit, paid, failed, **returned** |
| **Reserve** | part of the balance kept back against disputes |

## Do not confuse

- **Gross merchandise value / revenue**: all that buyers paid; the operator's commissions and fees. The first is not income.
- **Take rate / commission rate**: a result; a setting.
- **Pending / available / on hold**: earned but still returnable; payable now; frozen by a dispute.
- **Dispute / chargeback**: judged by you; judged by the bank, which takes the money from **you** first.
- **Refund / reversal of payout**: money to the buyer; money back from the seller. They happen at different times and the second may fail.
- **Seller of record / merchant of record**: whose name is on the sale; who took the card payment. Tax and refunds follow them, per country.
- **Deemed supplier, marketplace facilitator**: the law treats the platform as the seller **for tax**, whatever the contract says.
- **Order / seller / payout currency**: three choices. Fix the exchange rate on the suborder.

## Shapes

One marketplace: sellers share buyers and catalogue, and never see each other's sales. Marketplace as a service: two walls, the marketplace and the seller.
