# Fintech: glossary

Hold, move, change or lend other people's money. Money that only pays for your goods: `ecommerce`. Money that covers a risk: `insurance`.

## Entities

| Entity | What gets missed |
|---|---|
| **Identity check** | has a level **and an end date** |
| **Account** | belongs to one currency; open, frozen, closed |
| **Posting** | one line on one account. **Never changed, never deleted** |
| **Transaction** | two or more postings that sum to zero, per currency |
| **Hold** | lowers what can be spent, not the balance: placed, taken, released, expired |
| **Payment** | an order to the outside world: created, sent, **unknown**, settled, failed, returned |
| **Payee** | a change of its details is a new risk |
| **Rate quote** | a price for seconds |
| **Reconciliation item** | our line against the bank's: matched, open, explained |

## Do not confuse

- **Balance / available**: all postings; less holds, plus agreed credit.
- **Reverse / refund / chargeback / return**: our mistake; goodwill; forced by the card firm; the bank sent it back. Each is a **new** transaction.
- **Debit / credit**: sides of a book, not minus and plus. A customer's balance is **our debt**, so a deposit credits it.
- **Value date / posting date**: counts from; written on.
- **Clearing / settlement**: agreed; paid.
- **Failed / unknown**: did not go; we do not know. Never repeat an unknown one blindly.
- **False alarm / cleared**: cleared has a written reason.

## Money as data

Smallest unit plus currency: 2 digits for most, 0 for yen, **3 for Kuwait or Bahrain**. Rates as exact decimals. One written rounding rule, and one account for the leftover.

## Shapes

Licensed yourself · on a licensed partner's back · software for firms' own money. In the second the partner's rules, and its right to stop you, are part of the product.
