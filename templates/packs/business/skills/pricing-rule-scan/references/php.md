# PHP: Laravel Eloquent + brick/money or moneyphp

- **Money type and default rounding:** `decimal:2` cast reads a string; brick/money needs an explicit `RoundingMode`
- **Proration / anchor primitive (safe):** Carbon `addMonthNoOverflow` clamps; `addMonth` overflows (Jan 31 → Mar 3)
- **Snapshot shape (safe):** casts on `order_items`
