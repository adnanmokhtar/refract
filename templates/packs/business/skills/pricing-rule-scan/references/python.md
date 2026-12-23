# Python: Django ORM + DRF, SQLAlchemy

- **Money type and default rounding:** `Decimal`; `quantize` without `rounding=` takes the context (half-even); py-moneyed / django-money
- **Proration / anchor primitive (safe):** `dateutil.relativedelta(months=1)` clamps; `date.replace(month=…)` raises on day 31
- **Snapshot shape (safe):** `DecimalField` copies on `OrderItem`
