# Billing platforms: Stripe, Chargebee, Recurly, Paddle

- Stripe amounts are integers in the currency's smallest unit: `500` is ¥500 but $5.00.
- `proration_behavior` and `billing_cycle_anchor_config.day_of_month` (clamps short months) are the platform's own; Stripe test clocks prove them.
- Safe snapshot: the Price id on the subscription item.
