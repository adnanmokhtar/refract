# Affiliate: glossary

Outsiders send customers and are paid **when something is bought or signed**. Paid per view: advertising. A customer inviting a friend for a gift: referral. The outsider sells the goods: `marketplace`.

## Entities

| Entity | What gets missed |
|---|---|
| **Affiliate** | a business you pay: identity, tax papers, bank details, and **how they bring traffic** |
| **Offer** | what is paid, for what, for how long. Each change makes a new version |
| **Click** | the start of the claim; has an own id |
| **Coupon** | a second way to name the affiliate, with no click |
| **Conversion** | one order, by the shop's order number: pending, approved, refused, taken back |
| **Attribution** | why this affiliate got it. Store the reason |
| **Commission** | pending, payable, paid; taken back |
| **Balance** | sum of entries; may be negative |
| **Payout** | many commissions, one transfer: planned, sent, paid, returned |

## Do not confuse

- **Pending / payable / paid**: may vanish; is owed; has gone. **Never show one sum called "earned".**
- **Refused / taken back**: never valid; was valid until the refund.
- **Window / cookie life**: how long a click counts by contract; how long the browser remembers. Browsers cut the second.
- **Hold time / minimum payout**: waits for refunds; waits for enough money.
- **Percent of sale**: of what? With tax, shipping, discount? Say so.
- **Postback / pixel**: the shop's server tells you; the buyer's browser does, if nothing blocks it.
- **Affiliate / network / merchant**: brings; sits between and pays; sells and owes.
- **New / existing customer**: many programmes pay only the first. Someone must define "new".

## Which proof is stronger

Click id returned by the shop's server, then coupon at checkout, then first-party cookie, then pixel. **Matching by device traits is weak and in Europe needs consent. Do not pay on it alone.**

In a network, a partner sees only the offers they joined, and a shop only its own partners' sales.
