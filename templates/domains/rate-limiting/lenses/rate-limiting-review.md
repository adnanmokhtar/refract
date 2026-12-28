# Rate limiting review lens: domain `rate-limiting`

Read by `@security-auditor` on top of its own review; `/probe-limits` uses it too. Find out first how many instances run (deploy files, serverless, workers). **!** blocks the merge.

- **!** A new public, sign-in, code-sending or costly route without a limit?
- **!** Where is the count kept? Check the library's default: often memory, which is no limit with two instances.
- **!** Can two calls at once both read "one left"? Can a crash leave a counter that never expires?
- **!** Can the caller change who is counted: a header, a new key, letter case, a URL parameter?
- **!** Is the address read from a header anyone can write?
- **!** Store down: what happens on this route? An alert?
- **!** Does the password hash, query or upload run before the check?
- **!** Sign-in and codes: by account **and** address? Can a stranger lock a victim out? Can codes be guessed across many sends?
- Can one call do the work of a hundred: batch, GraphQL alias, `ids[]`, page size?
- Are exports and model calls capped at once, and is the slot freed when the worker dies?
- Does our own client wait after a 429, or retry at once?
- Would an office behind one address be blocked?
- Does a plan upgrade take effect now?
- Is it used for billing? Does it drop provider webhooks?

A gateway limit counts when traffic cannot reach the service another way. A memory counter is fine for one process, or as the fallback while the store is down.
