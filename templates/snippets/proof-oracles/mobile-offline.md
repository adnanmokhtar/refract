# Proof oracles: mobile, offline writes and identity

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **D** is a booted device or emulator, **I** an instrumented or widget test, **A** the shipped artifact (merged manifest, signed entitlements, bundle), **S** a static trace. **No booted device means `SKIPPED`, never PASS**, and a host-only unit test proves no lifecycle, permission, link, push or background fix. Use a release or profile build. Run both platforms the product ships to; one is `PARTIAL`. **[K]** marks a command not re-checked: read the installed version first. Settled questions: [`../precedents/mobile.md`](../precedents/mobile.md).

## Offline kill

Airplane mode (`adb shell svc wifi disable && adb shell svc data disable`, Maestro
`setAirplaneMode`), submit, background + `am kill`, relaunch, restore the network, and count the
records on the server: exactly one. The proxy variant (mitmproxy drops the **response** of the first
POST) proves idempotency.

## Offline oracles

- Airplane mode: `adb shell svc wifi disable && adb shell svc data disable` (restore with `enable`); Maestro
  `setAirplaneMode: enabled`; iOS: Network Link Conditioner profile "100% Loss" on a device [K].
- Lost response: a proxy (mitmproxy) script that forwards the first POST to the server and kills the
  connection before the response reaches the app; or a mock server (MSW, `MockWebServer`
  `SocketPolicy.DISCONNECT_AFTER_REQUEST` [K], a `URLProtocol` stub) that records the request and then fails
  it. Assert the server-side count is 1 after the client's retry or replay.
- Rollback: the proxy or mock answers the optimistic mutation with 500 or 409; assert the screen shows the
  previous value and an error, and that a refetch in flight did not overwrite it.
- Identity switch: sign in as A, load data, queue one offline write, sign out, sign in as B; then inspect the
  screen, `adb shell run-as <pkg> ls databases files shared_prefs`, the simulator container
  (`xcrun simctl get_app_container booted <bundle> data`), and send a push to A's old token. On iOS also delete
  the app, reinstall it and launch: it must start signed out (Keychain items survive the uninstall). The web
  twin is § Accessibility and UI states, *Identity switch* (V123).
- Count, never assume: "exactly once" is a server-side count or a request log, not the absence of an error.

## Class variants

### V159. Offline writes: offline kill

- kill during enqueue; during upload; after the server commit and before the ack; during a local migration; token expired while offline; clock skew; two devices; logout with a pending outbox (never replayed as the next account)
- the drain trigger itself: reconnect, app start, the platform scheduler; a queue filled on one screen and drained with that screen closed
- a payload written by the previous app version and read by this one (a migration, or a discard the user is told about)
- a row that can never succeed (a 4xx): it reaches a terminal state the user can see, and the rows behind it are not blocked forever
- pass: each write reaches the server exactly once, under the account that made it

### V172. Replay identity: lost-response replay

- **Proof**: A write whose first response is dropped after the server committed it is applied exactly once when the client retries or the queue replays
- the first response dropped after the server commits; a timeout before the server answers; the app killed between send and response, then the queue replayed on next launch; two devices replaying one shared queue; a retry wrapper (axios-retry, dio_smart_retry, WorkManager backoff) around the call
- pass: one record per user action on the server, on every path; the key on the retry equals the key on the first attempt

### V173. Identity bleed: identity switch

- sign-out with an empty queue and with a non-empty queue; account switch without sign-out; token expiry while offline; a fresh install after an uninstall (iOS Keychain); every cache the root uses: query cache, persisted state, local DB, files and images, WebView cookies, scheduled work, push token
- pass: B sees none of A's data; A's queued writes are never sent under B's session; a fresh install starts signed out

### V174. Conflict policy: conflict and rollback

- the server rejects the optimistic write (409, 422, 500); a background refetch lands while the mutation is pending; two devices edit one record offline then sync; a device clock set a day ahead
- pass: the screen rolls back and says why; the entity's written policy holds (server-wins, versioned reject, merge or prompt); a skewed clock changes nothing
