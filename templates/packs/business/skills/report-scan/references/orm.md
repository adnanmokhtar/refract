# ORM aggregates

- Safe zones: Django `TruncDate('created_at', tzinfo=tz)`; Rails `group_by_day(…, time_zone:)`.
- Django: two `annotate(Sum())` over two relations multiply each other. `distinct=True` mends `Count` only; use a `Subquery` per parent.
