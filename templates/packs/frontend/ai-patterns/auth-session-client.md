---
name: auth-session-client
description: "Pattern: the client half of a login session. Use when adding or changing sign-in, token storage, refresh, logout, tab sync or a route guard, or when users are logged out at random or see the previous user's data."
kind: ai-pattern
pack: frontend
---

# Pattern: Auth Session (client)

> **Hard rule:** one module owns the session: where the credential lives, how it refreshes, how it is destroyed. No component reads the token from storage. Refresh is single-flight. Logout clears every cache and request, not only the token. No protected content renders before the guard has answered.

Every session claim cites three places: storage, refresh, logout. The server half (issue, rotate, revoke) belongs to the backend. A hosted SDK that owns storage, refresh and tab sync: use its calls, write no second session. The test harness's saved login (`tests/.auth/`) is another thing: `visual-check`.

## Where the token lives (the trade, not a verdict)

| Option | Buys | Costs |
|---|---|---|
| httpOnly cookie | script cannot read it; the server sees it on the first request | CSRF: `SameSite`, plus a token or origin check across sites; CORS credentials |
| In memory | nothing on disk | gone on reload: needs a refresh cookie, and a moment of "signing in" |
| `localStorage`, `sessionStorage` | survives reload, works with any host | any XSS reads it, a dependency's included; the server cannot see it |

Write the choice and its threat in a decision record. A recommendation that names no trade is not a decision.

## Where it goes per stack

| Stack | Transport | Guard | Refresh |
|---|---|---|---|
| Next (App Router) | httpOnly cookie, read on the server | `proxy.ts` (before 16 `middleware.ts`), and a check beside the data | server |
| Nuxt | httpOnly cookie + server route | route middleware | Nitro route |
| SvelteKit | cookie read in `hooks.server.ts` | `+layout.server.ts`, and each protected load | server hook |
| Angular | interceptor + session service | `CanActivate` | the interceptor |
| SPA with a BFF | cookie to the BFF | router guard | the BFF; the SPA retries once |
| SPA with a bearer token | token in memory + refresh cookie | router guard | response interceptor |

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

`finally` clears a failed refresh too. A failed refresh runs the full logout.

## Logout, in this order

1. End the session on the server and drop the local credential.
2. Abort requests in flight: a late answer must not write into the next user's cache.
3. **Clear** the query cache. Invalidate would fetch again.
4. Reset stores that hold user data; keep theme and language.
5. Close sockets.
6. Tell the other tabs: `BroadcastChannel`, else the `storage` event. Send the event, never the token. The same for a change of user.
7. Go to the public page.

## Guard

The session has three states: `unknown`, `authenticated`, `anonymous`. While `unknown`, draw a waiting state: the login page flashes if you treat it as anonymous, protected content flashes if you treat it as authenticated. Decide in the router, before the view mounts; on a server-rendered page, on the server. The API still checks every call.

## Detectors (cite-or-halt)

1. **Storage read outside the session module:** `rg -n "(localStorage|sessionStorage)\.(get|set|remove)Item\(\s*['\"\`][^'\"\`]*(token|jwt|auth|session)" src`
2. **Refresh with no single flight:** `rg -n "refresh(Token|Session)?\(|/auth/refresh" src`, then look for a shared promise in that module.
3. **Logout that misses a step:** read each logout body against the seven steps.
4. **No tab sync:** `rg -n "BroadcastChannel|addEventListener\(['\"]storage" src` finds nothing while the browser holds session state.
5. **Protected route with no guard:** list the routes, list the guards, compare (`routing-scan` § 6).
6. **Paste blocked or `autocomplete="off"` on a credential field** (SC 3.3.8): `a11y-code-scan` § 11.
7. **Credential in an address, a log or an error report:** `rg -n '[?&](token|access_token|id_token|jwt)=' src` and `rg -n 'console\.(log|info|debug)\(.*(token|session)' src`. Check what the error tracker scrubs.

## Closure verbs

`centralize-session` · `single-flight-refresh` · `complete-logout` · `sync-tabs` · `guard-at-route` · `unblock-credential-field` · `halt-handoff` (rotation and revocation: backend; socket re-auth: `realtime-client.md`).
