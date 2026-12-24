# Public API review lens: domain `public-api`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/public-api-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. For each changed route write one request as an outside caller, and the exact answer. Then ask. **!** blocks the merge.

- ! Who outside can call it? "Internal for now" but reachable is public.
- ! Is the answer built field by field? Which column would leak if added tomorrow? Look inside nested objects too.
- ! Does another account's id give 404 on read, change and delete?
- ! Can this key's scope see each personal or cost field?
- ! Does the change break someone on a live version: removed, renamed, retyped, stricter, another code, default or order?
- ! Can the caller set a field meant for us?
- ! Does a retried create, or two at once, make two? Is the key kept per account and tied to the body?
- ! Is there a server maximum on every list, nested ones too?
- ! Is a key's secret stored, logged or sent in a URL?
- Does revoking work at once, and does rotation leave both keys working?
- Same error shape and status as the other routes, framework errors included?
- Is the order stable across pages? Is a bad cursor a 400?
- Is there a limit per key?
- Is the spec changed in the same diff, with nullability right?
- If something ends: headers, date, guide, and who still calls?
- Was a new version made for an optional field?

## Refute

Drop it when a global guard, serializer, schema or filter covers it: quote it, and show it runs on this route. "No one uses that field" needs usage numbers. A route behind a network rule is internal only when the rule is in the repo or shown. Still open: Unconfirmed, with the request that would settle it. Print every finding; note each question `found` or `looked, none`.
