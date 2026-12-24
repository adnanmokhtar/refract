# Import lens: domain `import`

Read by `@schema-reviewer` (database pack), else by `@code-reviewer`, on top of its own review. Cite `path:line`; say whose data goes wrong and whether anyone would notice. Read the form or service for one record beside it.

## Checklist

**Whose data**
- Is the tenant from the session, in the row and in the unique key?
- Are ids in the file looked up inside the tenant?
- Can the file set owner, role, status or a field this person may not edit?

**Same rules**
- Which checks, calculated values, history and events of the single save are skipped here?
- What is sent to people or systems for each row?

**Every row**
- Is each row checked, and each refusal reported with row, column and reason?
- Can a `catch` or filter drop one in silence?
- All or part: is it written down, and true when row 9,000 fails?

**Again**
- Same file twice; one key twice in a file; stopped half way: what is there?
- Are amounts set or added?
- Empty cell, missing column, record changed since: leave, clear or refuse?
- Can it be undone?

**Reading**
- Streamed, in a job? Limits on bytes, rows, columns and unpacked size before reading?
- Columns by name? Encoding, separator, dates, leading zeros, Arabic digits?

**Giving back**
- Are cells guarded against formulas in the report of refused rows?

**Around it**
- Can one import hold the workers or lock the table?
- Are person, file and counts recorded? When is the file deleted?

## Severity

- **BLOCKER**: tenant missing from row or key, or taken from the file; rows lost in silence; repeat doubles records or amounts; "all or nothing" that is not; whole file in memory or in the request; formula passed back; rules or permissions of the form skipped.
- **HIGH**: no limits; columns by position; newer change overwritten; starts from zero after a stop; no record of who; mass messages nobody chose.
