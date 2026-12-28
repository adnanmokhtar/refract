# Integrations review lens: domain `integrations`

Read by `@operability-reviewer` on top of its own review. Find the vendor client, the connection table and its keys even when the diff does not touch them. **!** blocks the merge.

- **!** Does a call skip the vendor client, or have no timeout?
- **!** Is the connection found by an id from the request, with no tenant from the session?
- **!** Is a create retried with no key the vendor honours?
- **!** Is vendor data inserted without a unique key on the vendor's id, or stored with no schema?
- **!** Is a webhook used before its signature is checked on the raw body?
- **!** Is a token or whole header or payload stored or logged readable?
- Can two workers refresh one token together? Is a rotated refresh token saved? Does `needs_reauth` survive the throw?
- Is an event marked processed outside the transaction of its effect?
- Can an older update win over a newer one?
- Is a transaction open during the call? Does a user wait for something they did not ask for?
- If this webhook never arrives, what repairs the row? Can that repair delete rows after a partial listing?
- Vendor down for an hour: what does the user see, what piles up, who is told?

"The endpoint needs login", "the URL is secret" and "the vendor is reliable" clear nothing. A single stateless lookup with a server-owned key needs no vault, upsert or comparison.
