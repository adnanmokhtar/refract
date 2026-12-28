# Search review lens: domain `search`

Read by `@performance-reviewer` on top of its own review; `/search-audit` runs it against a real index. Follow one record: saved, changed, hidden, deleted, searched by its owner and by another tenant. **!** blocks the merge.

- **!** Which line adds the tenant filter, from the session? Suggestions, facets, counts, similar items too?
- **!** Do role, owner, unpublished and deleted limit the results?
- **!** Can the text typed change the filter?
- **!** Is the index written inside the request, or before the commit?
- **!** Engine down: an error page, a hang, or "no results"?
- Are partial answers shown as complete?
- Does the fallback keep the filters, and can it overload the database?
- Do hide, bulk change, import and a renamed parent reach the index?
- Can an old event win over a new one? Is a refused write seen?
- Does the document carry cost, notes or personal data nobody searches?
- Is a new filter field declared, and must the index be rebuilt before this code runs?
- Same language analysis for document and query?
- Can an older answer replace a newer one while typing?
- Vectors: does a small tenant still get results after filtering?

An index per tenant replaces the filter only if its name comes from the session. A client-wide timeout counts.
