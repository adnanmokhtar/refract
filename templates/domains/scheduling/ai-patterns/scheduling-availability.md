---
name: scheduling-availability
description: "Pattern: Scheduling (timezone-correct, recurrence-safe, conflict-free, DST-aware)"
kind: ai-pattern
---

# Pattern: Scheduling (timezone-correct, recurrence-safe, conflict-free, DST-aware)

**Use it** for appointments, room or equipment booking, and events that repeat at a local time.

**Not** for "30 days from now" (an instant is enough), for a log of what happened (UTC), or for background job timing (the queue's own scheduler).

## Booking: the database decides

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE TABLE bookings (
  id           uuid PRIMARY KEY,
  tenant_id    uuid NOT NULL,
  resource_id  uuid NOT NULL,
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

If each side has a buffer, two neighbours need both; put it on one side when one gap is meant.

```ts
async function hold(req: HoldRequest, me: User): Promise<Booking> {
  const again = await bookings.byKey(me.id, req.key);
  if (again) return again;                                  // double click, retry
  const res = await resources.get(req.resourceId, me.tenantId);
  const start = toInstant(req.localStart, res.zone);        // throws on a time that does not exist
  const end = start.add({ minutes: res.durationFor(req.serviceId) });
  if (start.epochMilliseconds <= clock.now()) throw new InThePast();
  if (!res.isOpen(start, end)) throw new OutsideHours();
  try {
    return await db.tx(async (tx) => {
      await tx.bookings.releaseExpiredHolds(res.id);        // a constraint cannot look at the clock
      return tx.bookings.insert({ /* … */ status: 'held', holdUntil: clock.plus(HOLD_TIME) });
    });
  } catch (e) {
    if (isUniqueViolation(e)) return bookings.byKey(me.id, req.key);
    if (isExclusionViolation(e)) throw new SlotTaken();     // 409, with fresh slots
    throw e;
  }
}
```

Confirming is an update that requires `status = 'held'` and the hold still running, and must cope with payment landing late: rebook if still free, else refund. No exclusion constraint in your database: `SELECT … FOR UPDATE` on the resource row, check, insert, in one transaction. A unique key on the start time alone works only when all slots have one length.

## Local time to instant

```ts
function toInstant(local: string, zone: string): Temporal.Instant {
  return Temporal.PlainDateTime.from(local)
    .toZonedDateTime(zone, { disambiguation: 'reject' })    // throws on the missing AND the double hour
    .toInstant();
}
```

Catch it and apply your written choice (`'compatible'`: later for the missing hour, first for the double one). Other libraries do not complain. Luxon moves 02:30 to 03:30 and calls it valid: compare the local time you get back with the one you gave.

## Repeats

Keep `{ rule, localStart, zone, exceptions }`. Expand in **local** time, then convert each result with `toInstant`. The common JavaScript `rrule` library calculates in plain UTC: give it the local time written as if it were UTC, read its answers as local time, and only then apply the zone. Converting the start to UTC first puts late-evening events on the wrong weekday.

Limit by window and count. Give each occurrence a stable key (series and original local start), so an exception, a booking and a reminder point at the same one.

## Free slots

For the asked day **in the resource's zone**: working hours, minus blackouts, minus `blocked` ranges. Step in local time. Return the instant and the zone. The list is a suggestion; the insert decides.

## Prove it

- Twenty requests at once for one slot: one booking, nineteen clear refusals.
- Weekly 09:00 across both clock changes: always 09:00.
- 02:30 on the day it is missing, 01:30 on the day it is double: your written choice.
- Server set to another zone (`TZ=Pacific/Auckland`): same results.
- A booking moved, then the old reminder fires: nothing is sent.
