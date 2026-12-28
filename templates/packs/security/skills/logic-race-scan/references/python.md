# logic-race-scan: Python

- **Conditional update.** Django `filter(pk=id, bal__gte=n).update(bal=F('bal') - n)` → count; SQLAlchemy `update(…).where(…)` → `rowcount`. **Lock.** `select_for_update()` in `transaction.atomic()`; `.with_for_update()`.
- `get_or_create` is safe only with a `UniqueConstraint`.
- `float("nan")` and `Decimal("NaN")` parse; `FloatField` for money is the finding. `lru_cache` and module dictionaries are per process.
- A FastAPI override of the permission dependency proves nothing.
