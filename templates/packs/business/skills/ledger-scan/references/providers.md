# Providers: Stripe and regional PSPs

- **Immutability / balance controls (safe):** the provider's balance transactions and payouts are the external system of record (§6)
- **Idempotent posting (§3):** the provider key derived from the business id (Stripe prunes keys after ≥ 24 h)
