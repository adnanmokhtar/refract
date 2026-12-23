# GraphQL: what the server does by default

A 200 with `errors[]` is the protocol, not a finding. In `[Item!]!` one `null` item makes the whole `data` null; `[Item]!` or a filtered source clears it. A `DataLoader` created at module scope caches across requests and users; create it in the request context.
