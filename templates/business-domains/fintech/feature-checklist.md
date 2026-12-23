# Fintech: feature checklist

## Customer

- [ ] Open an account; go on later; know what is missing.
- [ ] Balance and available, and why they differ.
- [ ] Send, plan, repeat; fee, rate and arrival **before** confirming.
- [ ] Warning if the payee's name does not fit.
- [ ] History in plain names; search; export.
- [ ] Freeze a card at once; report fraud day and night.
- [ ] Statements; tax papers.
- [ ] Complain; close.

## Money core

- [ ] Double-entry ledger: postings only added.
- [ ] Idempotency key, forced by the database.
- [ ] Holds with an end.
- [ ] Ledger reconciliation against bank, card firm and partner, every day.
- [ ] Waiting account for unknown money.
- [ ] Customers' money kept apart, compared daily.
- [ ] Interest and fees, repeatable for a past day.

## Control

- [ ] Identity levels and limits.
- [ ] Sanctions lists for customers, owners and payees; again each day.
- [ ] Alerts with case, notes, decision.
- [ ] Freeze: account, payee, country, payment kind.
- [ ] Two people for corrections, limits, large payouts.
- [ ] Record of who saw and did what; only added to, kept apart from the app.
- [ ] Reports to the authority.

## Operations

- [ ] Payments with unknown state.
- [ ] Returns and disputes with dates.
- [ ] Switch a provider off.
- [ ] Look at a customer without acting as them.

## Things v1s commonly miss

- The state "unknown".
- Returns weeks after.
- A book per movement instead of one balance field.
- Leftover cents.
- Bank holidays and cut-off times.
- Papers that run out.
- Money for a closed account.
- Death, guardians, bankruptcy, court orders.
- Two people on one account.
- Names in other scripts, on sanctions lists and at banks.
- What customers see when the partner is down.
- Leaving: another bank, another partner, with all data.

## Things often over-built

- Shares, crypto and loans beside payments: each its own licence.
- Many currencies without need.
- Fraud scores by AI before simple rules and limits.
- An own core for a single prepaid card.
- An own identity check.
- Software for other firms before your own works.
- Metal cards.
