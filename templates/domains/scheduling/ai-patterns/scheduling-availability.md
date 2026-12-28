---
name: scheduling-availability
description: "Pattern: Scheduling (timezone-correct, recurrence-safe, conflict-free, DST-aware)"
kind: ai-pattern
---

# Pattern: Scheduling (timezone-correct, recurrence-safe, conflict-free, DST-aware)

For appointments, room or equipment booking, and events that repeat at a local time. "30 days from now" needs only an instant; a log of what happened, UTC.

## Booking: the database decides

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE TABLE bookings (
  id uuid PRIMARY KEY, tenant_id uuid NOT NULL, resource_id uuid NOT NULL,
  local_start  timestamp NOT NULL,            -- what was agreed: 2026-11-02 09:00
  zone         text NOT NULL,                 -- Africa/Cairo
  starts_at    timestamptz NOT NULL,          -- worked out; again when zone rules change
  ends_at      timestamptz NOT NULL,
  blocked      tstzrange NOT NULL,            -- [starts - buffer, ends + buffer)
  status       text NOT NULL,                 -- held | confirmed | cancelled
  hold_until   timestamptz,
  booked_by    uuid NOT NULL,
  request_key  text NOT NULL,
  UNIQUE (booked_by, request_key),
  EXCLUDE USING gist (resource_id WITH =, blocked WITH &&) WHERE (status IN ('held', 'confirmed'))
);
```

- If each side has a buffer, two neighbours need both; put it on one side when one gap is meant.
- **Release the resource's expired holds in the inserting transaction**: a constraint cannot look at the clock.
- A unique violation is the same request again: return that booking. An exclusion violation is a 409 with fresh slots.
- **Confirming** requires `status = 'held'` and the hold still running, and copes with payment landing late: rebook if still free, else refund.
- **Moving** is one update. Cancel then book can lose both.
- No exclusion constraint in your database: `SELECT … FOR UPDATE` on the resource row, check, insert. A unique start time works only when all slots have one length. Classes with several places: count under a lock on the class.
- Checked on the server: the future by its own clock, opening hours, duration, a resource of this tenant.

## Local time to instant

`Temporal.PlainDateTime.from(local).toZonedDateTime(zone, { disambiguation: 'reject' })` throws on the missing **and** the double hour; catch it and apply your written choice (`'compatible'`: later for the missing hour, first for the double one). Other libraries do not complain: Luxon moves 02:30 to 03:30 and calls it valid, so compare the local time you get back with the one you gave. `new Date('2026-03-08 09:00')` uses the server's zone. `EST` and `+02:00` are not zones.

## Repeats

Keep `{ rule, localStart, zone, exceptions }`; to change one day keep an exception, never split the series. Expand in **local** time, then convert each result. The common JavaScript `rrule` library calculates in plain UTC: give it the local time written as if it were UTC, read its answers as local time, and only then apply the zone. Converting the start to UTC first puts late-evening events on the wrong weekday.

Give each occurrence a stable key (series and original local start), so an exception, a booking and a reminder point at the same one. "Monthly on the 31st" skips short months in the standard: ask the product owner what is meant.

## Free slots

For the asked day **in the resource's zone**: working hours, minus blackouts, minus `blocked` ranges. Step in local time. Return the instant and the zone. The list is a suggestion; the insert decides.

Prove: twenty requests at once for one slot, one booking; weekly 09:00 across both clock changes; 02:30 on the day it is missing and 01:30 on the day it is double; the server on `TZ=Pacific/Auckland`, same results; a moved booking's old reminder sends nothing.
