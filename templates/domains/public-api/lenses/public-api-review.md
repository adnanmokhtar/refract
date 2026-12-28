# Public API review lens: domain `public-api`

Read by `@security-auditor` on top of its own review. For each changed route write one request as an outside caller, and the exact answer. **!** blocks the merge.

- **!** Who outside can call it? "Internal for now" but reachable is public.
- **!** Which column would leak if added tomorrow? Look inside nested objects too.
- **!** Does another account's id give 404 on read, change **and** delete?
- **!** May this key's scope see each personal or cost field?
- **!** Does it break someone on a live version: removed, renamed, retyped, stricter, another code, default or order?
- **!** Can the caller set a field meant for us?
- **!** Does a retried create, or two at once, make two? Is the key per account and tied to the body?
- **!** A server maximum on every list, nested ones too?
- **!** Is a key's secret stored, logged or sent in a URL?
- Does revoking work at once, and does rotation leave both keys working?
- Same error shape as other routes, framework errors included?
- Order stable across pages? A bad cursor a 400?
- A limit per key?
- Spec changed in the same diff, nullability right?
- If something ends: headers, date, guide, and who still calls?

"No one uses that field" needs usage numbers. A route is internal only when the network rule is in the repo or shown.
