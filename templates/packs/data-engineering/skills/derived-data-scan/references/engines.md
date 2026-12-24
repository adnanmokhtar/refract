# Time buckets by engine

| Engine or library | Words to read | Right form |
|---|---|---|
| Postgres | `AT TIME ZONE`, `date_trunc` (three arguments from version 12), `date_bin`, `generate_series`, `REFRESH MATERIALIZED VIEW` | `timestamptz`: `ts at time zone tz`. Naive UTC: `(ts at time zone 'UTC') at time zone tz` |
| MySQL, MariaDB | `CONVERT_TZ`, `DATE()`, the session `time_zone` | zone tables loaded, or convert in the app; number offsets only where there is no daylight saving |
| BigQuery | `DATE(ts, tz)`, `TIMESTAMP_TRUNC(ts, DAY, tz)` | the zone argument |
| Snowflake | `CONVERT_TIMEZONE` | three arguments on a naive column |
| ClickHouse | `toStartOfDay(ts, tz)`, `toStartOfWeek` mode | the zone argument; state the week mode |
| Django | `Trunc*`, `TruncDate`, `__range` | `tzinfo=`; `__gte` and `__lt` |
| Rails groupdate | `group_by_day` | `time_zone:` |
| Laravel | `whereBetween` on a time | `>=` and `<` |

Naive columns by ORM: Prisma `DateTime` without `@db.Timestamptz`, TypeORM `type: 'timestamp'`, MikroORM `columnType: 'timestamp'`, Drizzle `timestamp()` without `withTimezone`.
