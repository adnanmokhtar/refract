# Queue lens: domain `background-jobs`

Read by `@operability-reviewer` on top of its own review. Cite `path:line`; name the moment it breaks. Read producer and worker together; half a pair is unread, not fine. With the distributed-systems pack, take delivery, dual-write and retry rows from `messaging-scan`, `dual-write-scan` and `retry-deadline-scan`.

## Checklist

**Adding**
- Is the job added in the same commit as its record (outbox), or beside it?
- What makes two clicks one job? Does a finished or failed job with that id block or allow the next?
- Ids only? Tenant in it? Any secret or personal data?
- Do jobs already waiting still fit the new shape?

**Running**
- Killed after the outside call, before the mark: what does the second run do?
- Is the key to the provider the same on every try?
- Record gone, cancelled or changed since: does it notice?
- Tenant context set before the first query?
- How long can it run, next to its lock or visibility time? A deadline on each outside call?
- Does a long one save its place in the same transaction as its batch?

**Failing**
- How many tries, how far apart, set here or by default? Is bad data tried again?
- Can an error be caught and the job still end as done?
- Where do dead jobs go, who is told, how are they run again?

**Sharing**
- Can one tenant or one long job hold every worker?
- Workers × concurrency against the database pool and the provider's limit?
- What happens to a running job at deploy? Can a schedule fire twice, or be missed?

**Waiting**
- Does a user wait on this with nothing to look at?

## Severity

- **BLOCKER**: money or messages repeated by a retry; endless retry, or dead jobs nobody sees; error swallowed; secret in the payload; job added outside the commit; one tenant can stop the rest.
- **HIGH**: long work with no saved place; lock shorter than the work; no time limit; user left waiting; no log or measure.
