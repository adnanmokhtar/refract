# ORM aggregates

- **Aggregates:** Prisma `groupBy` / `aggregate`, TypeORM `getRawMany` with `SUM`, Sequelize `fn('SUM')`, Django `annotate(Sum())` / `aggregate`, SQLAlchemy `func.sum`, Rails `.sum` / `.group`, Eloquent `->sum()`, EF `GroupBy().Sum()`
- **Zone-aware bucket (safe):** Django `TruncDate('created_at', tzinfo=tz)`; Rails `group_by_day(…, time_zone:)`
- **Fan-out guard (safe):** `Subquery`/`OuterRef` per parent; `distinct=True` on `Count`
