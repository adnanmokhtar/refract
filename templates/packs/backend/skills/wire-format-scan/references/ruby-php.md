# Ruby and PHP: what changes a value

**Rails**: `Time.now` and `Time.parse` use the system zone, `Time.current` and `Time.zone.parse` the app's. `to_f` on money in a serializer or a job. A `BigDecimal` in JSON is a string by default. ActiveJob carries a `BigDecimal`; Sidekiq arguments need a string.
**PHP**: a `decimal` column is a string from PDO; `(float)` or a `float` cast on the model undoes it, `decimal:2` keeps it. `json_encode` of a float can print `10.1` or 17 digits (`serialize_precision`). `Carbon::parse` with no zone uses the app's.
