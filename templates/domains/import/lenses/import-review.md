# Import lens: domain `import`

Read by `@schema-reviewer` (database pack), else by `@code-reviewer`, on top of its own review. Say whose data goes wrong and whether anyone would notice. Read the form or service for one record beside it. **!** blocks the merge.

- **!** Tenant from the session, in the row **and** the unique key? Ids in the file looked up inside the tenant?
- **!** Can the file set owner, role, status or a field this person may not edit?
- **!** Which checks, calculated values, history and events of the single save are skipped here?
- **!** Can a `catch` or filter drop a row in silence?
- **!** All or part: written down, and true when row 9,000 fails?
- **!** Same file twice, one key twice in a file, stopped half way: what is there? Are amounts set or added?
- **!** Streamed in a job, with limits on bytes, rows, columns and unpacked size before reading?
- **!** Are cells guarded against formulas in the report of refused rows?
- Empty cell, missing column, record changed since: leave, clear or refuse?
- What is sent to people or systems for each row?
- Columns by name? Encoding, separator, dates, leading zeros, Arabic digits?
- Can one import hold the workers or lock the table?
- Are person, file and counts recorded? Can it be undone? When is the file deleted?
