# Fintech: core flows

## Open an account

Data → identity → sanctions and public-office lists (former holders, family, associates too) → risk → open with limits, or a person decides. Firms: owners too. Refused: say as much as the law allows. **Checks come again**: lists daily, papers when they run out (limits fall until renewed), all of it when something changes.

## Every movement

One database step: write all postings, sum zero, update balances, note the idempotency key. **All or nothing.** Two spends at once: one waits, then sees the new balance.

## Money in

Announced → pending → **confirmed by the bank** → posted. Card and direct debit can come back weeks later: decide how much may be spent before. Money with no known owner goes to a waiting account, not to a guess.

## Money out

Enough available, limits, payee, lists, risk → **hold** → send with a key of our own → answer:

- settled: hold becomes posting;
- failed: hold released;
- **no answer: unknown. Ask the provider; do not send again, do not release.**
- returned later: new transaction back.

New payee or new device: extra proof, maybe a pause. Show whether the name fits the account.

## Between two customers

Both postings together. Two currencies: four postings, through our exchange accounts, at the rate that was agreed.

## Card

Hold → taken later, perhaps for more or less, in parts, or never → released. A claim may come without a hold.

## Close the day

Our books against bank, card firm and partner, line by line. Each difference has an owner and an age. **Books and customers' money match every day**, or someone senior knows today.

## Correct

Never edit. Reverse with a link and a reason, then post right. Two people for corrections by hand.

## Watch

Rules on speed, splitting, places, change of habit → alert → a person → closed with reason or reported to the authority. **The customer is not told of a report.** Freezing obeys the law, not anger.

## Dispute

Taken in → deadlines → in some countries money back for the time being → evidence → end. Entries for each step.

## Lend

Can they pay → offer with full cost → contract → instalments → late: help first → written off, still owed.

## Close

Balance out, holds ended, last statement, records kept. Forgotten accounts go to the state by law in some places.

## Cannot be undone

A payment settled at once · crypto sent · a report filed · data sent to a bureau.

## Must be safe to repeat

Everything above. Twice as many for: payouts, interest, fees, bank files, messages from providers.
