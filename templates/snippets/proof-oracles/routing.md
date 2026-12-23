# Proof oracles: routing

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Build gate** (V115, V116 (Next 16 request APIs), V131): The framework's production build fails on the boundary violation before the fix and passes after it; on the Next App Router, `next build` exits 0 with no `missing-suspense-with-csr-bailout` in its log

## Client data and navigation oracles

Every oracle below runs on a production build (or a component test with MSW 3), fails on the unfixed
code first, and is re-run for each class variant. **Request count** (V106), **Request order** (V110)
and **State matrix** (V105) are reused as they stand for the client-data classes that need them.

## Open in new tab

`const [popup] = await Promise.all([context.waitForEvent('page'), el.click({ button: 'middle' })]);` (or
`click({ modifiers: ['ControlOrMeta'] })`), then `await expect(el).toHaveAttribute('href', /\/orders\//)`.
Fails first on an element that navigates through a click handler only: no page opens and there is no
`href`. A row that also contains a real link for the same action passes through that link.

## URL round trip

Set the view state through the UI (a filter, the sort, page 2, a tab, a search); then (a) `page.reload()`,
(b) `page.goBack()` after changing it once more, (c) open `page.url()` in a fresh `browser.newContext()`.
Each must show the same control values and the same rows. Search typing writes with `replace`, not one
history entry per keystroke: `history.length` grows by at most one per committed search.

## Garbage param

`page.goto('/orders/abc')`, `/orders/-1`, `/orders/%27`, `/list?page=-5&size=1e9&sort=%27`. Collect
`page.on('pageerror')` and the request log. Assert a handled state: the not-found view (SSR status 404)
or a normalized view (page 1): zero `pageerror`, and no request whose URL contains `NaN`, `undefined`
or `null`.

## Unknown URL

`const r = await page.goto('/__refract_404_probe');` On SSR or a static host that knows the route table,
`expect(r.status()).toBe(404)`. On an SPA behind a history fallback the status is 200: assert the
not-found heading and a link home instead, and that the home page did **not** render (a soft 404).

## Redirect hop count

For each of the protected route, the login route and the root, signed in and signed out: count
`framenavigated` on the main frame for 3 s after `goto` (fail above 2), catch `net::ERR_TOO_MANY_REDIRECTS`,
and walk `response.request().redirectedFrom()` (server chain ≤ 1 hop).

## First protected frame

Signed out, `page.on('request')` from before `goto(protectedRoute)`. Assert no request to a protected API
path fired before the URL reached the login route, and that a screenshot taken at `waitUntil: 'commit'`
plus the first `requestAnimationFrame` shows no protected content. Whether the server refuses those
requests is the security pack's proof, not this one.

## Class variants

### V125. Navigation by click on a non-link: open in new tab

- a table row, a card, an image, an icon, a breadcrumb and a menu item that navigate through a click handler, in each router present
- pass: middle-click and Ctrl/Cmd-click open a new page and the element exposes an `href`; a row that also holds a real link for the same target passes through that link

### V126. View state kept only in component state: URL round trip

- filter, sort, page, page size, tab, date range, search
- pass: reload, back/forward and a fresh context on the copied URL show the same controls and rows; a typed search adds at most one history entry

### V127. Route or search params not validated: garbage param

- `/orders/abc`, `/orders/-1`, `/orders/%27`, `?page=-5&size=1e9&sort=%27`; a defaulted destructure (`const { id = '' } = useParams()`); a cast with no parse
- pass: a not-found view (SSR 404) or a normalized view, zero `pageerror`, no request URL carrying `NaN`, `undefined` or `null`

### V128. Unknown URL with no catch-all, or a soft 404: unknown URL

- **Proof**: A path no route matches answers 404 (SSR) or renders not-found content with a way home (SPA; 200 allowed)
- an SSR or static host that knows the route table; an SPA behind a history fallback; an unmatched child of a nested layout; a locale prefix
- pass: 404 where the host knows the table; on an SPA, the not-found heading and a link home, and the home page did not render

### V129. Redirect loop: redirect hop count

- the protected route, the sign-in route and the root, each signed in and signed out; an expired session (a 401 from the API → one redirect, no loop); a trailing-slash or locale prefix; a deep link with `?redirect=`
- pass: at most one server hop, at most two main-frame navigations in 3 s, no `ERR_TOO_MANY_REDIRECTS`

### V130. Protected content painted before the guard redirects: first protected frame

- **Proof**: Signed out, opening a protected route sends no protected API request and paints no protected content before the redirect
- a hard load of the protected route; a client navigation from a public page; a session that expires mid-session
- pass: no protected API request before the URL reaches sign-in, and no protected content in the first frame

### V131. Next `useSearchParams` with no `<Suspense>` boundary: build gate

- a page or a layout that reads `useSearchParams()` in a client component with no `<Suspense>` above it; Next App Router only
- pass: `next build` exits 0 with no `missing-suspense-with-csr-bailout` line, and the route still prerenders
