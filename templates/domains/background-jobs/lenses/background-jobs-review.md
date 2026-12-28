# Queue lens: domain `background-jobs`

Read by `@operability-reviewer` on top of its own review. Name the moment it breaks. Producer and worker are read together; half a pair is unread, not fine. With the distributed-systems pack, take delivery, dual-write and retry rows from `messaging-scan`, `dual-write-scan` and `retry-deadline-scan`. **!** blocks the merge.

- **!** Is the job added in the same commit as its record (outbox), or beside it?
- **!** Killed after the outside call, before the mark: what does the second run do? Is the provider's key the same on every try?
- **!** How many tries, how far apart, set here or by default? Is bad data tried again?
- **!** Can an error be caught and the job still end as done?
- **!** Where do dead jobs go, who is told, how are they run again?
- **!** Can one tenant or one long job hold every worker?
- What makes two clicks one job? Does a **failed** job with that id block the next?
- Do jobs already waiting fit the new shape?
- Record gone, cancelled or changed since: does it notice?
- Tenant context set before the first query?
- How long can it run, next to its lock or visibility time? Does a long one save its place in its batch's transaction?
- Workers × concurrency against the database pool and the provider's limit?
- What happens to a running job at deploy? Can a schedule fire twice, or be missed?
- Does a user wait on this with nothing to look at?
