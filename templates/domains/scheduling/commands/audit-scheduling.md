---
description: "Audits bookings, appointments, calendars, availability, recurring events or reminders, or explains a double booking or a time an hour off: races, clock changes, time zones, endless repeats, wrong reminders. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-scheduling [<path | feature>]

Finds what would book one slot twice, or show, repeat or remind at the wrong time. Reads code and migrations; books nothing.

List every place that saves, compares, expands or shows a time for people: tables, booking, moving and cancelling, availability, repeats, reminders, imports and calendar feeds, screens, admin tools. Bookings made by an admin, an import or a sync are the ones that go round the guard. A constraint counts only when you have read its migration.

**Work three cases by hand** with the code's own functions: two requests at the same moment; a weekly event across the next clock change in a zone the product serves; a late-evening event for a viewer in another zone. Where a pure function exists, run it in a scratch file with `TZ` set to two values.

Then put each question to every place. A finding falls only to the quote that clears it; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Two people, one slot**
- B1 ! Can two requests both find it free? Safe: an exclusion or unique constraint that covers this case, or a lock on the resource before the check.
- B2 ! Do all writers meet that guard: moves, admin, import, sync, a repeating series?
- B3 Does it cover buffers, holds, and different lengths? A unique start time misses 10:00 to 11:00 against 10:30.
- B4 Ranges half-open everywhere, code and database alike?
- B5 Do holds end? What if payment lands after?
- B6 Does cancelling free the slot, and can a move lose both?
- B7 Does a repeated request book twice, or return someone else's booking by a key that is not per caller?

**The right moment**
- T1 ! A time saved without a zone, or read in the server's zone?
- T2 For the future, is the agreed local time kept, so changed clock rules can be applied?
- T3 ! Do repeats add days or seconds to an instant? Is the library given local time?
- T4 The missing and the double hour: is the choice written, and does the code do that?
- T5 "Today", week edges and working hours in the resource's zone? An all-day event a date?
- T6 Is the zone shown to a viewer elsewhere? Does the calendar feed carry it?

**What may be booked**
- A1 ! Can a caller book, see or move something of another tenant or person?
- A2 Past times, closed hours, duration and notice checked on the server?

**Repeats and reminders**
- R1 ! An expansion without a bound, or bounded by the caller's number?
- R2 Do changes to one occurrence, "this and later", and all, keep past ones and exceptions?
- R3 Does a reminder check the booking again, go once, and move with it?
- R4 If the job was down at the time, is the reminder lost, or sent after the event?

## Report

```
## Scheduling audit: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   files read=<n>/<n>
Guard: <constraint or lock, path:line>   Saved as: <columns, path:line>   Repeats: <library, path:line>   Zones served: <…>
Cases by hand: <case> → <result, expected>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <who comes at the wrong time or finds the slot taken, with a real date>. Fix: <…>
Unconfirmed: <path:line> · <what would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. A line per finding, low ones too, worst first.
