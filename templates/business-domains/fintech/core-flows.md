# Fintech: core flows

## Open an account

Identity → sanctions and public-office lists (former holders, family and associates too) → risk → open with limits, or a person decides. Firms: owners too. Refused: say as much as the law allows. **Checks come again**: lists daily, papers when they run out (limits fall until renewed), all of it when something changes.

## Every movement

One database step: all postings, sum zero, balances, idempotency key. Same key with another amount is refused, not answered with the old result; the key belongs to its customer.

## Money in

Pending until **confirmed by the bank**. Card and direct debit can come back weeks later: decide how much may be spent before. Money with no known owner goes to a waiting account, not to a guess.

## Money out

Available, limits, payee, lists, risk → **hold** → send with a key of our own → answer:

- settled: hold becomes posting; failed: hold released;
- **no answer: unknown. Ask the provider; do not send again, do not release;**
- returned later: a new transaction back, also when the account has closed.

New payee or new device: extra proof, maybe a pause.

## Two currencies

Four postings, through our exchange accounts, at the rate that was agreed, not one asked again at execution.

## Card

The hold is taken later, perhaps for more or less, in parts, or never. A claim may come without a hold, or after it expired.

## Close the day

Our books against bank, card firm and partner, line by line; each difference has an owner and an age. **Books and customers' money match every day**, or someone senior knows today.

## Correct

Never edit. Reverse with a link and a reason, then post right. Two people for corrections by hand.

## Watch

Alert → a person → closed with a reason, or reported. **The customer is not told of a report.** Freezing obeys the law, and stops interest and standing orders as the rule says.

## Lend

Can they pay → offer with full cost → contract → instalments → late: help first → written off, **still owed**.

## Close

Holds ended, last statement, records kept. Forgotten accounts go to the state by law in some places.

**Cannot be undone:** an instant payment · crypto sent · a report filed · data sent to a bureau.
**Safe to repeat:** all of it, above all payouts, interest, fees, bank files (also a corrected file that repeats half) and provider messages.
