# Proof oracles: routing

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Build gate** (V115, V116 (Next 16 request APIs), V131): the framework's production build fails on the boundary violation before the fix and passes after it; on the Next App Router, `next build` exits 0 with no `missing-suspense-with-csr-bailout` in its log

## Client data and navigation oracles

A production build, or a component test with MSW 3. **Request count** (V106), **Request order** (V110) and **State matrix** (V105) are
in [`ui-states.md`](ui-states.md).

## Open in new tab

Middle-click (or `click({ modifiers: ['ControlOrMeta'] })`) while waiting for the context's `page` event, and assert the element has the
`href`. Fails first on an element that navigates through a click handler only.

## URL round trip

Set the view state through the UI (a filter, the sort, page 2, a tab, a search); then (a) reload, (b) `goBack()` after changing it once
more, (c) open the URL in a fresh `browser.newContext()`. Each shows the same control values and rows. Search typing writes with
`replace`: `history.length` grows by at most one per committed search.

## Garbage param

Open the V127 URLs, collecting `pageerror` and the request log. Assert a handled state (the not-found view, SSR status 404, or a
normalized page 1), zero `pageerror`, and no request whose URL contains `NaN`, `undefined` or `null`.

## Unknown URL

Open `/__refract_404_probe`. On SSR or a static host that knows the route table the status is 404. On an SPA behind a history fallback
it is 200: assert the not-found heading and a link home instead, and that the home page did **not** render (a soft 404).

## Redirect hop count

For each of the protected route, the login route and the root, signed in and signed out: count `framenavigated` on the main frame for
3 s after `goto` (fail above 2), catch `net::ERR_TOO_MANY_REDIRECTS`, and walk `response.request().redirectedFrom()` (server chain ≤ 1
hop).

## First protected frame

Signed out, listen from before `goto(protectedRoute)`: no request to a protected API path fires before the URL reaches the login route,
and a screenshot at `waitUntil: 'commit'` plus the first `requestAnimationFrame` shows no protected content. Whether the server refuses
those requests is the security pack's proof, not this one.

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

- **Proof**: a path no route matches answers 404 (SSR) or renders not-found content with a way home (SPA; 200 allowed)
- an unmatched child of a nested layout; a locale prefix; both kinds of host
- pass: 404 where the host knows the table; on an SPA, the not-found heading and a link home, and the home page did not render

### V129. Redirect loop: redirect hop count

- an expired session (a 401 from the API → one redirect, no loop); a trailing-slash or locale prefix; a deep link with `?redirect=`; each route signed in and signed out
- pass: at most one server hop, at most two main-frame navigations in 3 s, no `ERR_TOO_MANY_REDIRECTS`

### V130. Protected content painted before the guard redirects: first protected frame

- **Proof**: signed out, opening a protected route sends no protected API request and paints no protected content before the redirect
- a hard load of the protected route; a client navigation from a public page; a session that expires mid-session
- pass: no protected API request before the URL reaches sign-in, and no protected content in the first frame

### V131. Next `useSearchParams` with no `<Suspense>` boundary: build gate

- a page or a layout that reads `useSearchParams()` in a client component with no `<Suspense>` above it; Next App Router only
- pass: `next build` exits 0 with no `missing-suspense-with-csr-bailout` line, and the route still prerenders
