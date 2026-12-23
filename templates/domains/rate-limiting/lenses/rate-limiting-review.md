# Rate limiting review lens: domain `rate-limiting`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/rate-limiting-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. Find out how many instances run (deploy files, serverless, workers). Then ask of each changed route and limiter. **!** blocks the merge.

- ! Is a new public, sign-in, code-sending or costly route without a limit?
- ! Where is the count kept? In memory with more than one instance is no limit. Check the library's default.
- ! Can two calls at once both read "one left"? Can a crash leave a counter that never expires?
- ! Who is counted? Can the caller change it: a header, a new key, a random id, letter case, a URL parameter?
- ! Is the address read from a header anyone can write?
- ! Store down: what happens on this route? Is there an alert?
- ! Does the expensive part run before the check (password hash, query, upload)?
- ! For sign-in and codes: by account **and** address? Can a stranger lock a victim out? Can codes be guessed across many sends?
- Can one call do the work of a hundred: batch, GraphQL alias, `ids[]`, page size?
- Is running at once capped for exports and model calls, and is the slot freed when the worker dies?
- Does one tenant's use touch another's?
- 429, `Retry-After`, shared error shape? Does our own client wait, or retry at once?
- Would an office behind one address be blocked?
- Do plan limits come from the plan's data? Does an upgrade take effect now?
- Is it used for billing?

## Refute

Drop it when a gateway, framework guard or shared limiter covers this route: quote its config, and show traffic cannot reach the service another way. A memory counter is fine for one process, or as the fallback while the store is down. Still open: Unconfirmed, with the probe that settles it. Print every finding; note each question `found` or `looked, none`.
