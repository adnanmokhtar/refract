# Ruby: Rails ActiveRecord + money-rails

- **Money type and default rounding:** `BigDecimal`; `money` 7 half-up, 6 half-even; `monetize :price_cents`
- **Proration / anchor primitive (safe):** `+ 1.month` / `advance(months:)` clamp
- **Snapshot shape (safe):** `price_cents` + `price_currency` on the line
