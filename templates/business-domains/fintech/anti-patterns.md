# Fintech: anti-patterns

## Numbers

- "Times 100" for every currency. A sum with no currency.
- Rounded in three places in three ways; leftover cents that vanish.
- 32-bit numbers for cents: full at 21 million.

## Books

- One balance field, changed in place; balance and postings in two steps.
- Balance from a delayed copy used to allow a payment.
- Euro against dollar in one entry.
- Fee and payment in separate transactions: one fails.
- Correction by script, no reason. Test entries among real ones.

## Twice

- **Timeout taken as failure: released and sent again.**
- Idempotency key kept in a cache that is emptied.
- The provider's message arrives before our own row is saved.
- Database lock held while the provider is asked.

## Holds and returns

- Hold left after cancel. A tip above the hold, refused.
- Money spent that then came back.
- "Sent" shown as "arrived".

## Control

- Lists checked at the start only; owners and payees not.
- Name match exact: one letter in another script escapes.
- Hits cleared in bulk; alerts closed with "ok".
- "Your account is under investigation for laundering."
- Ten payments of 990 with a limit at 1,000.
- New phone, new payee, largest payment: three teams each saw one.

## Exchange

- Quote without an end: customers trade against you.
- Weekend: markets closed, rate stands.

## Statements and running

- Last month's statement changes; its period runs in the server's zone.
- Identity papers in an open bucket.
- Differences of "only 12 euros", every day, for a year.
- "All systems fine" while payouts wait since noon: watch age, not errors.
- Backup never restored and compared with the bank.
