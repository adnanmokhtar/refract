# Settings review lens: domain `settings`

> **Who reads this.** `@code-reviewer`, when its brief names `lens: .claude/lenses/settings-review.md`. It adds to the reader's own review; `/audit-settings` is the whole-system version.

Read the changed files whole and note everything wrong. For each changed key find **every** reader, then follow one change: screen, request, row, cache, effect. Then ask. **!** blocks the merge.

- ! Whose value is it? Tenant and user in the query and in the cache key?
- ! Who may change it, checked where? Is the target taken from the session?
- ! Does another place work out this key itself, with another order or default?
- ! Can a secret reach the browser, a log, the cache or the history?
- ! What happens to existing customers when this ships? Does a missing or bad value switch protection off?
- ! Can a user loosen the organisation's policy?
- Is the value typed and checked on write? Is `"false"` treated as true anywhere?
- Is anything reading the new key? Is anything still reading the removed one?
- Is the cache cleared after the commit, and on other instances?
- Do running jobs and open sessions follow the change? Should they?
- Can a stale form overwrite newer values?
- Does the change touch the past: invoices, reports, agreed terms?
- Is it recorded, with who and the old value?
- Is "not set" kept apart from "set to the default"?
- Is it a gradual release that belongs in the flag system?
- Is a stored address or path later opened by the server?

## Refute

Drop it when the settings service, its schema or a guard covers it: quote it, and show this reader or writer uses it. A key with no tenant level needs no tenant in its key. A public key such as a browser analytics id is not a secret. Still open: Unconfirmed, with the change that would show it. Print every finding; note each question `found` or `looked, none`.
