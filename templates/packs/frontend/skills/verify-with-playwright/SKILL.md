---
name: verify-with-playwright
description: "Proves a UI change works in the running app: drives the browser through the changed flow, an invalid entry and a person without the right, in each language, with pictures, requests and console errors. Did anything else change: visual-check."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: verify-with-playwright

Does the change work, in the running app, now? Every "works" names the picture, the address and what was waited for. Drive it through `@playwright/mcp`; written `.spec.ts` files are another job.

In Claude Code each tool is `mcp__<server>__<tool>`; the server is in `.mcp.json` (`detect-mcp.sh --apply` writes it). Not configured: stop, and name another browser server if one is there; do not switch by yourself. Act by a ref from `browser_snapshot`, passed as `target`; one `browser_wait_for` lasts at most 30 s; the session comes by `browser_set_storage_state` or `browser_cookie_set` (server started with `--caps=storage`). A tool name the server does not have does nothing: report it, never count it as run.

**To look, act and look again with no script**, as two people at once if need be: [`scripts/play.mjs`](scripts/play.mjs) (`start`, `open`, `do`, `look`,
`close`; its header is its manual). It needs the project's own Playwright, opens no window, and tells after each act what the page
changed, what was sent and what failed.

## Run

1. **Address.** `dev-server-start`. A route behind sign-in: the session and the blocked-page rule are `visual-check`'s.
2. **Requirements first.** The change serves a card: read its `requirements.md` (`study-before-build.md` § 6), else the card. Every line that reaches a screen is walked, as each role it names. A line no screen serves is `MISSING`.
3. **Then the diff:** routes, new or changed writes, the guards or rules touched. No reachable route: say so.
4. **Three flows, not one:**

| Flow | What proves it |
|---|---|
| The thing works | a sign that appears only **after** the server answered; the request went once with the right status |
| One invalid entry | the error shows, is tied to its field, and **no** write was sent |
| One person without the right | opening the address directly is refused; a hidden button proves nothing |

A flow that cannot exist is `n/a — <reason>`, never left out. Pictures go to `.playwright-mcp/<ts>/`. Stop at the first failure and keep the picture, the console and the snapshot.

5. **Languages.** Find how the project switches before switching: a path (`/ar/…`), a cookie then navigate, a switch on screen (it keeps the session), or one build per language (its own server, or `n/a`). Never reload with a made-up `?lang=`: it can sign the run out. A translated login page is a blocked page. Then 375, 768 and 1280 wide.
6. **Clean up.** Stop the server only if this run started it.

## Output

```
verify-with-playwright — <feature/route>
  url:       <address>
  flows:     3 (happy path + validation failure + unauthorised direct-URL)
  derived:   from diff <a>..<b> -> <files> -> <route>
  spec:      R1 PASS (<role>) · R2 MISSING — <what no screen offers>     (no card -> "none")
  locale:    <how it switched> -> <address>
  failures:  0
  screenshots: <paths>
  console:   0 errors
  outcome:   PASS
```

PASS needs at least one navigate, one wait confirmed by a snapshot, one picture, no console error on load, and every requirement line in `spec:`. A 4xx or 5xx is written down, not retried. No credentials: stop; never invent or commit one.
