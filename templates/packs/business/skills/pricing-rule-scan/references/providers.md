# Billing providers: Stripe, Chargebee, Recurly, Paddle

- **Money type and default rounding:** integer minor units on the wire (Stripe `amount`, `unit_amount`)
- **Proration / anchor primitive (safe):** Stripe `proration_behavior`, `billing_cycle_anchor_config.day_of_month` (clamps short months); test clocks are the oracle
- **Snapshot shape (safe):** the Price object id stored on the subscription item
