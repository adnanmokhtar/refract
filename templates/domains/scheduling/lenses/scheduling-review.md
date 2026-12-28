# Scheduling review lens: domain `scheduling`

Read by `@operability-reviewer` on top of its own review. When the business pack's `report-scan` has rows for §8 or §9 (business zone, business days), confirm or refute those rows instead of grading the class twice. Take one booking at 23:30 local time in the week the clocks change, with a customer in another zone, and follow it. **!** blocks the merge.

- **!** Two requests in the same moment: which line or constraint refuses the second?
- **!** Does this new writer (move, admin, import, sync) meet that guard?
- **!** Is a time saved or read without a named zone, or in the server's by accident?
- **!** Does a repeat add days to an instant?
- **!** Can an expansion run without end?
- **!** Can the caller touch another person's or tenant's booking?
- Does the guard include buffers, holds and different lengths?
- Ranges half-open in code and database alike?
- For future times, is the agreed local time kept, not only UTC?
- What does this library do at the missing hour and the double hour?
- Is "today" in the resource's zone? Is an all-day event a date?
- Are past, closed and too-short-notice bookings refused on the server?
- Does pressing twice book twice?
- Moved or cancelled: is the slot free, the old reminder silent, the calendar changed?
- One occurrence changed: do the others and the past stay?
- Does the viewer see which zone is meant?

A constraint counts for the rows its `WHERE` includes. An instant alone is right for things already past.
