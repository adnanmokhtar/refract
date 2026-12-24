# Fintech: anti-patterns

What an ordinary code review does not see.

## Numbers

- Floats anywhere, also in the browser and in JSON.
- "Times 100" for every currency.
- Sum with no currency.
- Rounded in three places in three ways.
- Leftover cents that vanish. Give them an account.
- 32-bit numbers for cents: full at 21 million.

## Books

- One balance field, changed in place.
- Postings edited to fix a mistake.
- Balance and postings in two steps.
- Balance from a delayed copy used to allow a payment.
- Euro against dollar in one entry.
- Fee and payment in separate transactions: one fails.
- Correction by script, no reason.
- Test entries among real ones.

## Twice

- Check, then write: two payments pass.
- Key kept in a cache that is emptied.
- Same key, other amount: refuse, do not return the old answer.
- Key not tied to its customer: one sees another's payment.
- **Timeout taken as failure: released and sent again.**
- Provider's message handled before our own row is saved.
- Interest run on three servers.
- A bank file loaded twice; or a corrected file that repeats half.
- Lock held while the provider is asked.

## Holds and returns

- Hold left after cancel.
- Hold expired; the claim comes a day later.
- Tip more than the hold: refused.
- Return booked to a closed account.
- Money spent that then came back.
- "Sent" shown as "arrived".

## Control

- Lists checked at the start only; owners and payees not.
- Name match exact: one letter in another script escapes.
- Hits cleared in bulk.
- Alerts closed with "ok".
- A frozen account still receives interest, or still pays by a standing order.
- "Your account is under investigation for laundering."
- Ten payments of 990 with a limit at 1,000.
- Limits per account, five accounts.
- New phone, new payee, largest payment: three teams each saw one.

## Exchange

- Quote without an end: customers trade against you.
- Rate asked again when executing.
- Margin not shown.
- Weekend: markets closed, rate stands.

## Statements and data

- Last month's statement changes.
- Period in the server's zone.
- "ACH-CR-12345" as a description.
- Identity papers in an open bucket.
- Account numbers in logs.

## Running

- Differences of "only 12 euros", every day, for a year.
- Bank holiday unknown.
- One partner for all, and no plan without it.
- "All systems fine" while payouts wait since noon: watch age, not errors.
- Backup never restored and compared with the bank.
