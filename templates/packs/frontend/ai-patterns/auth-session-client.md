---
name: auth-session-client
description: "Pattern: the client half of a login session. Use when adding or changing sign-in, token storage, refresh, logout, tab sync or a route guard, or when users are logged out at random or see the previous user's data."
kind: ai-pattern
pack: frontend
---

# Pattern: Auth Session (client)

> **Hard rule:** one module owns the session: where the credential lives, how it refreshes, how it is destroyed. No component reads the token from storage. Refresh is single-flight. Logout clears every cache and request, not only the token. No protected content renders before the guard has answered.

The server half (issue, rotate, revoke) belongs to the backend. A hosted SDK that owns storage, refresh and tab sync: use its calls, write no second session.

## Where the token lives (the trade, not a verdict)

| Option | Buys | Costs |
|---|---|---|
| httpOnly cookie | script cannot read it; the server sees it on the first request | CSRF: `SameSite`, plus a token or origin check across sites; CORS credentials |
| In memory | nothing on disk | gone on reload: needs a refresh cookie, and a moment of "signing in" |
| `localStorage`, `sessionStorage` | survives reload, works with any host | any XSS reads it, a dependency's included; the server cannot see it |

Write the choice and its threat in a decision record.

Guards: Next `proxy.ts` (before 16 `middleware.ts`) **and** a check beside the data; SvelteKit each protected `load`, not only the layout's; elsewhere the router's own. With a BFF or a server framework the refresh happens on the server, and the browser retries once.

**Moving from one transport to another:** still one module, with one branch inside for the source. Only the side holding the refresh credential refreshes. Logout clears both transports until the old one is deleted.

## Refresh

Six requests, one expired token, six 401s. With a rotating refresh token, five refreshes lose and the user is logged out while working.

```ts
let inFlight: Promise<void> | null = null;

const refreshOnce = () => (inFlight ??= api.refresh().finally(() => { inFlight = null; }));

onResponseError(async (error, request) => {
  if (error.status !== 401 || request.retried) throw error; // one retry per request
  await refreshOnce();
  return retry({ ...request, retried: true });
});
```

A failed refresh runs the full logout.

## Logout, in this order

1. End the session on the server and drop the local credential.
2. Abort requests in flight: a late answer must not write into the next user's cache.
3. **Clear** the query cache. Invalidate would fetch again.
4. Reset stores that hold user data; keep theme and language.
5. Close sockets.
6. Tell the other tabs: `BroadcastChannel`, else the `storage` event. Send the event, never the token. The same for a change of user.
7. Go to the public page.

## Guard

The session has three states: `unknown`, `authenticated`, `anonymous`. While `unknown`, draw a waiting state: the login page flashes if you treat it as anonymous, protected content flashes if you treat it as authenticated.

## Detectors (cite-or-halt)

1. Storage read outside the session module. 2. Refresh with no shared promise. 3. Logout that misses one of the seven steps. 4. No `BroadcastChannel` or `storage` listener while the browser holds session state. 5. Protected route with no guard (`routing-scan` § 6). 6. Paste blocked or `autocomplete="off"` on a credential field (`a11y-code-scan` § 11). 7. Credential in an address, a log or an error report: check what the error tracker scrubs.

## Closure verbs

`centralize-session` · `single-flight-refresh` · `complete-logout` · `sync-tabs` · `guard-at-route` · `unblock-credential-field` · `halt-handoff` (rotation and revocation: backend; socket re-auth: `realtime-client.md`).
