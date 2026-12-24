# Marketplace: core flows

## Seller joins

Apply → identity and business check → bank account verified → accept terms (version, time) → review → active → list.

- They may prepare listings early. **They cannot sell before a payout is possible.**
- Check again when documents expire, when name, owner, country or bank change, and against sanctions lists on a schedule.
- A changed bank account pauses payouts and tells the seller at the old contact: it is the usual theft.

## List

Create → rules for the category → automatic check → person if flagged → live. An edit to title, category, pictures or a big price change goes back to review.

## Buy from several sellers

One cart, shown by seller with each one's shipping → **one payment** → in the same transaction: order, suborders, commission, exchange rate, tax.

If one seller is out of stock at that moment, decide in advance: drop their part and refund it, or stop the order.

## Fulfil

Each seller accepts within a deadline (else cancelled and refunded), ships, and the carrier confirms. One seller failing touches only its suborder.

## Release and pay

Delivered → hold period → pending becomes available → payout by schedule, above a minimum, only if verified and not frozen.

- The hold covers the return and complaint window. Paid before it ends, the operator carries the loss. Hold and reserve are in the seller's terms.
- The amount leaves "available" before the bank call, with one key per payout. "Paid" is set by the provider's confirmation. A returned payout goes back to the balance and stops until the bank details are fixed.

## Refund

The buyer is refunded first. Then entries reverse the seller's share **and** the commission, by the policy: does the operator return its fee, and who bears the payment fee and shipping?

If the seller was already paid, the balance goes negative: next sales cover it, then a claim. Say so in the terms.

## Dispute

Open → freeze that suborder's money → seller answers by a deadline → decision with written reason → refund, share or release. A bank chargeback closes the internal case, or the buyer is paid twice.

## Seller leaves or is suspended

Stop new sales. Finish or refund open orders. Hold the balance until the return window ends, then pay. The seller gets the reason and a way to appeal.

## Cannot be undone

Money that reached the seller's bank · a payment captured (only refunded) · a decision the buyer acted on · goods shipped.

## Must be safe to repeat

Place order · split · release · payout run · refund · every provider webhook.

## Always true

Buyer payments = sellers' balances + payouts + commission after provider fees + provider fees + tax held or paid on + refunds. A daily job checks it and stops payouts when it fails.
