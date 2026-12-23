# logic-race-scan: Python

- **Conditional update.** Django `filter(pk=id, bal__gte=n).update(bal=F('bal') - n)` → count; SQLAlchemy `update(T).where(T.id == id, T.bal >= n).values(bal=T.bal - n)` → `rowcount`.
- **Row lock.** `select_for_update()` in `transaction.atomic()`; `.with_for_update()`.
- **Unique insert.** `UniqueConstraint` with `get_or_create`, `bulk_create(ignore_conflicts=True)`, `on_conflict_do_nothing()`.
- `float("nan")` and `Decimal("NaN")` parse; `FloatField` for money is the finding. `lru_cache` and module dictionaries are per process.
- Role tests: `parametrize` with `force_login`; a FastAPI override of the permission dependency proves nothing.
