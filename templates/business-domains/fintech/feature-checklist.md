# Fintech: feature checklist

## Customer

- [ ] Open an account, go on later, know what is missing.
- [ ] Balance and available, and why they differ.
- [ ] Fee, rate and arrival **before** confirming; a warning if the payee's name does not fit.
- [ ] History in plain names, not "ACH-CR-12345".
- [ ] Freeze a card at once; report fraud day and night.
- [ ] Statements, tax papers, complaint, closing.

## Money core

- [ ] Double-entry ledger: postings only added.
- [ ] Idempotency key, forced by the database.
- [ ] Holds with an end.
- [ ] Ledger reconciliation against bank, card firm and partner, every day.
- [ ] Waiting account for unknown money; customers' money kept apart.
- [ ] Interest and fees, repeatable for a past day.

## Control

- [ ] Identity levels and limits, summed across one person's accounts.
- [ ] Sanctions lists for customers, owners and payees; again each day.
- [ ] Alerts with case, notes, decision; reports to the authority.
- [ ] Freeze by account, payee, country, payment kind.
- [ ] Two people for corrections, limits, large payouts.
- [ ] Record of who saw and did what, only added to, kept apart from the app.

## Operations

- [ ] Payments with unknown state; returns and disputes with dates.
- [ ] Switch a provider off.
- [ ] Look at a customer without acting as them.

## Reports

- [ ] Open reconciliation items by age and sum; age of the oldest unsent payout.
- [ ] Payments unknown, returned, failed; fraud loss; share of false alarms.
- [ ] Cash position before each cut-off.

## Things v1s commonly miss

- Bank holidays and cut-off times.
- Death, guardians, bankruptcy, court orders; two people on one account.
- Names in other scripts, on sanctions lists and at banks.
- What customers see when the partner is down.
- Leaving: another bank, another partner, with all data.

## Things often over-built

- Shares, crypto and loans beside payments: each its own licence.
- Many currencies without need.
- Learned fraud scores before simple rules and limits.
- An own core for a single prepaid card; an own identity check.
