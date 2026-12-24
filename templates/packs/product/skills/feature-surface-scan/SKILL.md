---
name: feature-surface-scan
description: "Use when asked whether a feature is finished, or for half-built screens before a launch: a button or call with no server route, a route nobody uses, links to pages that do not exist, coming-soon text and fake rows users can reach, buttons that do nothing. Web and mobile clients, any server framework."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: feature-surface-scan

Each side compiles and passes its own tests; only the join is broken. So read both ends: the call and the route, the link and the page, the button and what it does.

A candidate is a finding when it **ships** (not a test, seed, story or demo build), a user can **reach** it, **nothing answers it anywhere it could be answered**, and both ends are cited: the reference at `path:line`, and the counterpart or "none after the search".

## Run it

`bash scripts/feature-surface-scan.sh <root>` from this skill's folder. It lists the project's own parity tests, client wrappers, proxies and public routes, then runs `surface-map.py`, which joins routes, pages and references. Pass what the first groups show: `CLIENT=<wrapper names>`, `REASONS=<allow-list file>`, `ROUTES=<file of METHOD /path lines>` for a stack the script cannot read (Spring, ASP.NET, GraphQL). `FS1` to `FS5` are §1 to §5. `surface-map.py --inventory` prints every route, page and reference.

- `join: SUSPECT` or `blocked`: a prefix, version, wrapper or API folder is missing. Fix that and run again; never judge a broken join.
- A project test that covers a class: run it, print `controlled (<test>)`, and **read its allow-list**: an entry with no reason, or for a route the client does call, is a finding.

Without Bash: write three lists by hand, routes (with prefix), pages, and references (client calls, plain `fetch`, links, redirects, form actions). Then cross them, **one screen file after another**.

## Classes

### 1. A call nobody serves
- For **every** client call: is there a route with this method and this path, after the wrapper's base URL and the global prefix? A route with another verb does not count. A plain `fetch` beside the wrapper is where misses hide.
- What does the caller do when it fails? A failed permission, plan or module fetch that ends in "allow" is **critical**.
- Safe: a production proxy or rewrite serves it (a dev-server proxy does not count), a generated typed client, a call from one server to another service.
High.

### 2. A route nobody calls
- For **every** route: a screen, a mobile app, another service, a webhook sender, a cron, a partner? Or a line in the reasons file that says why?
- Does it write or delete? Then an unused route is risk, not only waste.
Low; medium when it writes; Hardening when it only reads and needs a login. With no client in the repo: `N/A`.

### 3. A link with no page
- For **every** `href`, `<Link>`, `navigate()`, `redirect()`, form action and route constant: does a page of the same app, or a GET route, answer it? A dynamic page matches by shape.
- Emails, push messages and server redirects link into the app too.
Medium; high in the main navigation.

### 4. A placeholder users can see
- Text: coming soon, lorem ipsum, not implemented, in the markup **and in the translation files**: which component shows the key, on which page?
- A mounted route that answers 501 or throws "not implemented".
- Rows written in the code where data belongs: a handler, hook or service that returns a literal list and asks no store. Read the whole function.
- A mock module or `USE_MOCKS=true` in a production build.
- Behind a flag? Read its value in every environment: off everywhere is Low.
High on a main or paid screen.

### 5. A control that does nothing
- For **every** button, link and form: does pressing it change something? Empty handler, `href="#"`, a `disabled` with no condition, a form with no action and no submit handler, a handler that only logs or shows a toast that says it worked.
- Safe: a form's empty submit beside a button that does the work; a control disabled by a permission or a pending request.
Medium.

## Prove it

Shapes: [`product-surface.md`](../../../../snippets/proof-oracles/product-surface.md) V409 (route join), V410 (page table), V411 (no placeholder), V412 (the press has an effect). Settled cases: [`precedents/product.md`](../../../../snippets/precedents/product.md) § 1 to § 9.

- §1, §2: the project's parity test extended, or one made from `--inventory`; on a running non-production app, the 404.
- §3: a test over the link targets. §4: render the page or call the handler. §5: press it and expect a request, a new page or a changed screen.
- Both ends read and cited is enough for §1 and §3. No harness for the others: Unconfirmed, with the test written out.
- A high row is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.
- A placeholder is a product decision: build, hide behind a flag that is off, or remove. Ask. Removing a route is asked too.

Many rows: group by cause (one wrapper with the wrong base is one finding with its places), fetches that decide access first, then navigation, then writes.

Neighbours, each when its pack is installed (without it, list the row tagged `owner pack <x> not installed`): a component nothing mounts, code-quality `dead-code-scan`; unknown URLs, frontend `routing-scan`; missing translations, frontend `i18n-scan`; loading and error states, ui-ux `ui-state-scan`; flags, devops `progressive-delivery`; never-built features, `/roadmap`; drift from an API spec, backend `http-contract-scan`.

## Output

```
<path:line>  high  §1 unserved call  <METHOD path>: <where it is reached, what the user gets>. Counterpart: <none | path:line>. Fix: <…>. Proof: <run | both ends read | unconfirmed: test>
§1 checked (31 → 1) · §2 controlled (<test>: exit 0) · §3 none · §4 1 found · §5 N/A (<why>)
```

All five classes get a state: `checked (k → m)`, `controlled`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (n)`.
