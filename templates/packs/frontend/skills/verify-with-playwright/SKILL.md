---
name: verify-with-playwright
description: "Use after a UI change to prove it works in the running app: drives the browser through the changed flow, an invalid entry and a person without the right, in each language, with pictures, requests and console errors."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: verify-with-playwright

Does the change work, in the running app, now? Every "works" names the picture, the address and what was waited for. Drive it through `@playwright/mcp`; written `.spec.ts` files are another job.

## The tools this skill calls

In Claude Code each is `mcp__<server>__<tool>`; the server is in `.mcp.json` (`detect-mcp.sh --apply` writes it). Not configured: stop, and name another browser server if one is there; do not switch by yourself.

| Need | Tool |
|---|---|
| open | `browser_navigate { url }` |
| read roles, names and refs | `browser_snapshot`, `browser_find { text }` |
| wait for text (at most 30 s) | `browser_wait_for { text \| textGone \| time }` |
| act | `browser_click`, `browser_type`, `browser_fill_form`, `browser_select_option`, `browser_press_key`: `target` is a ref from the snapshot |
| picture | `browser_take_screenshot { filename }` |
| console, requests | `browser_console_messages { level: "error" }`, `browser_network_requests { filter }` |
| script, size | `browser_evaluate { function }`, `browser_resize { width, height }` |
| session | `browser_set_storage_state`, `browser_cookie_set` (server started with `--caps=storage`) |

A name the server does not have does nothing: report it, never count it as run.

## Run

1. **Address.** `dev-server-start`. A route behind sign-in: the session and the blocked-page rule are `visual-check`'s.
2. **Requirements first.** The change serves a card: read its `requirements.md` (`study-before-build.md` § 6), else the card. Every line that reaches a screen is walked, as each role it names. A line no screen serves is `MISSING`.
3. **Then the diff.** `git diff` on the touched UI files gives the routes, the new or changed writes, and the guards or rules touched. No reachable route: say so.
4. **Three flows, not one:**

| Flow | What proves it |
|---|---|
| The thing works | a sign that appears only **after** the server answered |
| One invalid entry | the error shows, is tied to its field, and **no** write was sent |
| One person without the right | opening the address directly is refused; a hidden button proves nothing |

A flow that cannot exist is `n/a — <reason>`, never left out.

5. **Steps.** navigate, wait for the heading, snapshot, picture, act by role and name, wait for the result, check the request went once with the right status, picture, console errors. Pictures go to `.playwright-mcp/<ts>/`. Stop at the first failure and keep the picture, the console and the snapshot.
6. **Languages.** Find how the project switches before switching:

| How | Switch |
|---|---|
| in the path (`/ar/…`) | navigate to it |
| a cookie | set it, navigate again |
| a switch on screen | press it: it keeps the session |
| one build per language | its own server, or `n/a` |

Never reload with a made-up `?lang=`: it can sign the run out. A translated login page is a blocked page. Then 375, 768 and 1280 wide.

7. **Clean up.** Stop the server only if this run started it.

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

Neighbours: `visual-check` (did anything else change?), `a11y-scan`, `lighthouse-ci`.
