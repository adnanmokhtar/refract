---
description: "Use when asked to audit, review or check bookings, appointments, calendars, availability, recurring events or reminders, before release or after a double booking or a time that is an hour off. Finds races, clock-change and time-zone faults, endless repeats and wrong reminders. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-scheduling [<path | feature>]

Find what would book one slot twice, or show, repeat or remind at the wrong time. It reads code and migrations; it books nothing.

## How to run

1. **Scope.** List every place that saves, compares, expands or shows a time for people: tables, booking, moving and cancelling, availability, repeats, reminders, imports and calendar feeds, screens, admin tools. Print the count.
2. **Read every file whole.** Read freely first: write down everything wrong, in your own words, before the questions. Include the migrations; a constraint counts only when you have read it.
3. **Put each question to every place.** Bookings made by an admin, an import or a sync are the ones that go round the guard.
4. **Work three cases by hand** with the code's own functions: two requests at the same moment; a weekly event across the next clock change in a zone the product serves; a late-evening event for a viewer in another zone. Where a pure function exists, run it in a scratch file with `TZ` set to two values.
5. **Refute.** Reopen the lines and the constraint. Drop a finding only with the quote that clears it.
6. **Print everything**, then ask once more: what would a customer complain about that fits no question?

## The questions

**!** blocker. *Safe* is what clears it.

**Two people, one slot**
- **!** B1 Can two requests both find it free? *Safe:* an exclusion or unique constraint that covers this case, or a lock on the resource before the check.
- **!** B2 Do all writers meet that guard: moves, admin, import, sync, a repeating series?
- B3 Does the guard cover buffers, holds, and different lengths? A unique start time misses 10:00 to 11:00 against 10:30.
- B4 Are ranges half-open everywhere, code and database alike?
- B5 Do holds end? What if payment lands after?
- B6 Does cancelling free the slot, and can a move lose both?
- B7 Does a repeated request book twice, or return someone else's booking by a key that is not per caller?

**The right moment**
- **!** T1 Is a time saved without a zone, or read in the server's zone?
- T2 For the future, is the agreed local time kept, so changed clock rules can be applied?
- **!** T3 Do repeats add days or seconds to an instant? Is the library given local time?
- T4 What happens at the missing and the double hour? Is it written, and does the code do that?
- T5 Are "today", week edges and working hours in the resource's zone? Is an all-day event a date?
- T6 Is the zone shown to a viewer elsewhere? Does the calendar feed carry it?

**What may be booked**
- **!** A1 Can a caller book, see or move something of another tenant or person?
- A2 Are past times, closed hours, duration and notice checked on the server?

**Repeats and reminders**
- **!** R1 Is any expansion without a bound, or bounded by the caller's number?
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

NO-GO with any blocker. Every confirmed finding has its own line, low ones too, worst first, each complete by itself.
