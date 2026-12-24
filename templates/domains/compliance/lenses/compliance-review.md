# Compliance lens: domain `compliance`

Read by `@security-auditor` on top of its own review. Cite `path:line` or `table.column`; name the field. No inventory, or no word on which laws apply, is a finding; go on from the code. With the business pack, financial records erased or kept too long come from `ledger-scan`.

## Checklist

**New data**
- Which new column, JSON field, file or free text can hold personal data? Is it in the inventory, with reason, end, export and erasure?
- Is it needed at all? Health, faith, children, biometrics: who approved it?

**The end**
- What deletes it, and is that job scheduled, counted and watched?
- Is `deleted_at` the end, with the fields still readable?
- Do backups, exports, files and the warehouse end too? Does a restore bring people back?

**The copy**
- Does the export hold every table about the person, and nobody else's data?
- Who can start it and open the link, and for how long?

**The erasure**
- Does it reach every table, file, index, cache and vendor?
- What if one step fails: tried again, seen, or lost?
- What is kept, for which written reason, until when? Can a cascade delete the books?
- Do admin and scripts use the same path?

**Leaks**
- Personal data in a log, error report, analytics event, URL or queue?
- A new outside service: listed, with contract and country?
- Is a look at another person's data recorded, by id? Can that record be changed?

**Consent**
- Does anything load or send before yes? Is the yes stored with date and wording? Does no stop it?

**Alarm**
- Would a mass read or export be noticed? Is there a plan for the 72-hour notice?

## Severity

- **BLOCKER**: personal field outside the inventory; hidden instead of deleted; export or erasure missing a table; vendor not listed; personal data in logs or analytics; export open to a stranger; access record that can be edited; backups kept past the written period.
- **HIGH**: job not watched; look not recorded; vendor failure lost; consent not stored.
