# Caching lens: domain `caching`

Read by `@performance-reviewer` on top of its own review. Say who gets a wrong value, and how long. Read the loader and every write too. **!** blocks the merge.

- **!** What does the loader's result depend on (tenant, role, permissions, language, currency, flags, date)? Is each in the key, from the session?
- **!** Is it a permission decision, a secret, or personal data?
- **!** Can a CDN, browser or framework cache keep a signed-in answer?
- **!** Which writes change it: service, job, import, admin, raw SQL? Does each clear it, and the lists and totals it feeds?
- **!** A hot key expires under many requests: how many loads?
- **!** Is anything only in the cache: an accepted write, a session, a lock?
- Is the clear after the commit? Can a slow reader put the old value back?
- Do other nodes hear it? Does a new value shape get a new key?
- Is it used to decide money, stock or a limit?
- Is "not found" kept for seconds only? Can an error be stored as empty?
- Cache down: a timeout, then how many go to the source at once?
- Can free text make endless keys, or process memory grow without limit?
