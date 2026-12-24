# Fintech: glossary

Hold, move, change or lend other people's money. If money only pays for your goods, it is `ecommerce` with a payment firm. If it covers a risk, it is `insurance`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Customer** | person or firm; firms have owners behind them | applied, active, restricted, closed |
| **Identity check** | has a level and an end date | open, passed, failed, expired |
| **Account** | belongs to one currency | open, frozen, closed |
| **Posting** | one line on one account. **Never changed, never deleted** | |
| **Transaction** | two or more postings that sum to zero, per currency | pending, posted, reversed |
| **Hold** | promised, not gone: lowers what can be spent | placed, taken, released, expired |
| **Payment** | an order to the outside world | created, sent, **unknown**, settled, failed, returned |
| **Payee** | its details; a change is a new risk | new, trusted, blocked |
| **Rate quote** | a price for seconds | offered, taken, expired |
| **Limit** | per payment, day, month; by level | |
| **Alert, hit** | something for a person to decide | open, cleared, reported |
| **Reconciliation item** | our line against the bank's | matched, open, explained |
| **Dispute** | has deadlines set by others | |
| **Statement** | closed picture of a period | |

## Do not confuse

- **Balance / available**: all postings; less holds, plus agreed credit.
- **Authorise / capture / settle**: promise; claim; money arrives, days later.
- **Reverse / refund / chargeback / return**: our mistake; goodwill; forced by the card firm; the bank sent it back. Each is a **new** transaction.
- **Debit / credit**: sides of a book, not minus and plus. A customer's balance is **our debt**, so a deposit credits it.
- **Value date / posting date**: counts from; written on.
- **Clearing / settlement**: agreed; paid.
- **Customers' money / our money**: in separate accounts. Mixing them ends firms.
- **Failed / unknown**: did not go; we do not know. Never repeat an unknown one blindly.
- **Know the customer / watch the customer**: at the door; for ever.
- **False alarm / cleared**: with a written reason.
- **Rate shown / rate with our margin**.

## Money as data

Whole numbers in the smallest unit, plus currency. The unit differs: 2 digits for most, 0 for yen, 3 for Kuwait or Bahrain. Rates as exact decimals. One written rule for rounding, and one account for the leftover.

## Shapes

Licensed yourself · on a licensed partner's back · software for firms' own money. In the second the partner's rules and right to stop you are part of the product.
