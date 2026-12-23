# Marketplace: glossary

Many independent sellers, one checkout. The operator takes a share and pays the rest out. It does not own the goods. If orders have no seller, it is `ecommerce`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Seller** | a business you must identify before it is paid | applied, in review, approved, active, suspended, closed; refused |
| **Verification** | expires and is redone; never a yes/no field | submitted, in review, more needed, approved, refused, expired |
| **Listing** | one seller's offer. Several may point to one catalogue product | draft, in review, active, suspended, archived |
| **Order** | what the buyer sees: one payment | placed, partly fulfilled, completed, cancelled |
| **Suborder** | one seller's part, with its own shipping, status, cancel, refund and payout | created, accepted, shipped, delivered, released; cancelled, disputed |
| **Commission** | the operator's share, stored per suborder with the rule that gave it | fixed at placement; reversed by a new entry |
| **Seller balance** | pending, available, on hold | moved only by ledger entries |
| **Payout** | operator to seller's bank | scheduled, in transit, paid, failed, returned |
| **Reserve** | part of the balance kept back against disputes | held, released, used |
| **Dispute** | buyer against seller, judged by the operator | opened, seller answers, under review, resolved |

## Do not confuse

- **Gross merchandise value / revenue**: all that buyers paid; the operator's commissions and fees. The first is not income.
- **Take rate / commission rate**: the operator's income over that value, a result; what one seller agreed to, a setting.
- **Pending / available / on hold**: earned but still returnable; payable now; frozen by a dispute.
- **Dispute / chargeback**: judged by you; judged by the bank, which takes the money from **you** first.
- **Refund / reversal of payout**: money to the buyer; money back from the seller. They happen at different times and the second may fail.
- **KYC / KYB**: checking a person; checking a company and who owns it.
- **Seller of record / merchant of record**: whose name is on the sale; who took the card payment. Tax and refunds follow them, per country.
- **Deemed supplier, marketplace facilitator**: the law treats the platform as the seller **for tax**, whatever the contract says.
- **Catalogue product / listing**: the thing; one seller's price and stock for it.
- **Order currency / seller currency / payout currency**: three choices. Fix the exchange rate on the suborder.

## Shapes

One marketplace: sellers share buyers and catalogue, and never see each other's sales. Marketplace as a service: two walls, the marketplace and the seller. Business buyers add quotes, price per customer and payment terms.
