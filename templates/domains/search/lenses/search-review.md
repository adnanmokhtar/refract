# Search review lens: domain `search`

> **Who reads this.** `@performance-reviewer`, when its brief names `lens: .claude/lenses/search-review.md`. It adds to the reader's own review; `/search-audit` is the run against a real index.

Read the changed files whole and note everything wrong. Follow one record: saved, changed, hidden, deleted, and searched by its owner and by another tenant. Then ask of each changed query, index write and setting. **!** blocks the merge.

- ! Which line adds the tenant filter, and is it from the session? Suggestions, facets and counts too?
- ! Do role, owner, unpublished and deleted limit the results?
- ! Can the text typed change the filter?
- ! Is the index written inside the request, or before the commit?
- ! No timeout, or an error page when the engine is down?
- Is an engine failure or partial answer shown as "no results"?
- Does the fallback have the same filters, and can it overload the database?
- Do delete, hide, bulk change and import reach the index?
- Does the worker read the row again, so old events cannot win? Is a refused write seen?
- Are the document's fields chosen, without cost or personal data nobody searches?
- Are page size, depth, facets and query length limited? A leading wildcard?
- Is a new filter field declared, and does the index need rebuilding before this code runs?
- Same language analysis for documents and queries?
- Are ranking numbers in the one settings file, and checked on fixed queries?
- One request per keystroke, and can an older answer replace a newer one?
- Vectors: does a small tenant still get results after filtering?

## Refute

Drop it when the shared client, the engine's key or a setting covers it: quote it, and show this path uses it. An index per tenant replaces the filter only if its name comes from the session. A client-wide timeout counts. Still open: Unconfirmed, with the query that settles it. Print every finding; note each question `found` or `looked, none`.
