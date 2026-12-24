---
description: "Use when asked to audit, review or check a screen, page, form, component or UI change for accessibility, UX or design-system problems before launch, release or merge. Finds controls with no label or keyboard path, errors nobody hears, broken dialogs, missing loading, empty, error, permission and pending states, double submits, off-token colours, motion and misleading charts, each with path:line. Changes no code."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /design-review [path|screenshot]

A read-only audit. **This page holds every class; open another only where it says so.**

## 1. Scope and readers

Scope is the path, else the UI files of `git diff --name-only`, else the UI roots. No UI files and no screenshot: say so and stop. A screenshot alone shows looks only: say "DOM-blind for a11y".

- **About 60 source files or fewer: you read alone.** No helper, no detector skill. Read every file whole, once: components, routes, layouts, styles, tokens, hooks, API client, messages, stories, tests, `ai/design/`.
- **Larger:** run the scripts of `a11y-quick-check`, `ui-state-scan`, `design-token-audit`, `motion-audit` and, with charts, `chart-encoding-audit` (`bash <skill folder>/scripts/<skill>.sh <root>`), `design-token-audit/scripts/contrast.py` and the `state-matrix` lint (`--repo=.`); answer every row they print. Then split the FILES, not the classes, among at most 4 helpers (`ux-reviewer`, `design-system-guardian`), each reading freely, then § 2. You refute and merge.

**Read freely first.** Before § 2, write down everything wrong you see for the person using the screen: wrong text, broken flow, lost data. § 2 only adds what you missed.

## 2. The questions

List every field, every message shown after an action, every read and every write. Answer for **each item on its list**, never for a sample. Mark each line below `found` or `looked, none`.

**Every field and control**
- Name: a `<label for>` that matches its `id`, a wrapping label, `aria-label` or `aria-labelledby`? A placeholder, a nearby heading or an unlinked caption is not a name. Search boxes, selects and filters too.
- Icon-only or symbol-only button or link: `aria-label` or hidden text? Does the name contain the visible text?
- Image: `alt`, empty when decorative?
- `div`, `span`, `li` or `tr` with a click: is there a native control or a keyboard path for the same action?
- Focus: `outline` removed with no visible replacement? A positive `tabindex`? `aria-hidden` on something focusable?
- Target under 24×24 px and crowded? Drag as the only pointer path (a keyboard sensor is no answer)?
- Sign-in: paste blocked, `autocomplete="off"` on a credential, a split code that refuses a paste? The user's own email, phone or address with no `autocomplete`?
- A select or field that navigates or submits on change?

**Every message**
- Is it spoken? It needs `role="alert"`, or a `role="status"` / `aria-live` region that is in the page **before** the text arrives. A polite region mounted together with its text is a finding.
- Field error: does the field carry `aria-invalid` and point to the text with `aria-describedby`? Being near it, or red, is not a link.
- Validation on the first keystroke? A server's field errors shown only as a toast?
- A status told by colour alone?

**Dialogs, drawers, menus, tabs**
- Opened: focus moves in, Tab stays in, Escape closes, focus returns to the opener. Which of the four is missing?
- `tablist`, `menu`, `listbox`, `combobox`, `radiogroup`: arrow keys, and a selected or expanded state that changes?
- Content on hover: also on focus, closed by Escape?

**Every read**
- Waiting: a loader, not the empty state? Does it end (timeout, offline pause)?
- Empty: copy and an action? "Nothing yet" told apart from "nothing matches"?
- Failed: an error, not an empty list, zero or endless loader (`catch` to `[]`, `data ?? []`, state fields never read)? A retry or a way back? An error boundary on the route?
- 403: its own words and no retry? Compare siblings behind the same gate: one that offers "Try again" where another tells the 403 apart is a finding. 401: back to sign-in with the return path?
- A missing record: "not found", or a generic error?
- One failing part blanking the whole page (`Promise.all`)?
- A refetch that wipes the rows, or fails in silence over old rows?
- Offline: said, and a write kept or refused in plain sight?

**Every write**
- Can it be sent twice? The control must be **disabled** for the whole chain; a changed label or spinner is not enough. Does Enter resubmit?
- On failure: is it told, are the inputs kept, is an optimistic change rolled back?
- Delete or irreversible: a confirmation or an undo? Long form: a guard before leaving?

**Routes, layout, text**
- `lang` and `dir` on `<html>`, zoom not blocked, a distinct title per route? In a client router with no announcer, does focus move after navigation? A sticky bar over the focused control?
- Skip link, one `main`? Visual order against tab order? Data asked twice in one flow?
- 320 px: sideways scroll outside a table, long names cut with no way to read them? Text cut or overlapping in a stored screenshot?
- With an RTL locale: `left`/`right`, `ml-`/`pr-`, arrows that do not flip?

**Styles and components**
- A raw colour, size, `z-index` or default-palette class (`bg-blue-600`) where a token for that role exists? Name the token.
- A text and background pair below 4.5:1 (3:1 for large text and control edges), in **each** theme? Compute and print the ratio.
- A dark theme that misses a token, or a literal that does not flip?
- A hand-built copy of a component the system exports? A token nothing reads?

**Motion and media**
- Moves by itself for over 5 s with no pause (carousel, ticker, count-up, autoplay)?
- Scroll, parallax or JavaScript motion with no reduced-motion branch? A CSS reset does not stop JavaScript.
- `transition: all`, an animated `width`, `height` or `top`, over 400 ms on a frequent action, an endless loop after the data came?
- Video with no captions?

**Charts**
- Bars or areas not starting at zero; size mapped to radius; two value axes; a gap joined or drawn as 0; series told apart by colour alone or under 3:1; no unit; values only on hover; no text alternative?

**Checks and design files**
- An a11y test or story with a rule disabled, `test: 'todo'`, or no `wcag22aa` tag? (Contrast off in jsdom is right.)
- A `## State matrix`: a row per surface for all seven states (loading, empty, error, partial, permission, offline, stale) and for each write, delete, form and detail page? A real reason on each `n-a`, a test that exists behind each proof? (`state-matrix` lints it.)

## 3. Refute each candidate

Drop it when you can cite the line that answers it:
- a shared wrapper, headless library (Radix, React Aria, Headless UI, CDK) or native element (`showModal()`, `<details>`, `required`) already does it;
- a toast library with its own live region (sonner, react-hot-toast) speaks the message;
- the parent, child, layout or boundary renders the state;
- the exception is allowed: disabled controls and logos for contrast, inline links for size, a table in its own scroller, `alt=""` on decoration, muted video of 5 s or less, a saved draft in place of a leave guard;
- it is a token definition, a story, generated code, or colour the user chose.

More: [`precedents/ui.md`](../../../snippets/precedents/ui.md). AAA and 44 px targets are house rules.

**Finding:** the source shows the fault and a reachable screen shows it to a person. **Unconfirmed:** one link needs a render or an API answer; name the test that settles it. Never raise a guess, never drop a real one for lack of a browser. A computed value beats an opinion; a tie prints both as `[contested]`.

## 4. Report

**Every** confirmed finding, worst first, never the top ones or a count. One line each, opening with its own `path:line`: the faulty line itself (the input, the handler, the branch), never the function's first line or the caller.

```
1. src/checkout/Pay.tsx:41 — double submit · the button changes its label while pending but stays enabled; a second click pays twice.
   Fix: disabled={isPending}. Verify: two clicks on a held request send one.
```

- Different fixes are different lines; one wrapper fault is one line with its call sites counted. No path, no finding.
- Cleared code gets no row and no path, only a count.
- Then `Anything else wrong that no question named:` and its rows, `Verification: N candidates → a findings · b unconfirmed · c refuted`, the classes with none found, and `Human pass NOT RUN: screen reader, keyboard walk, zoom`. Never print "accessible" or "compliant".
- End with `## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, numbered, each with Fix and Verify, then re-run ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). To fix: `/enhance-ui`, `/align` for an existing token, `/redesign` for structure.
- Save to `ai/audits/<YYYYMMDD>-design.md` when `ai/` exists.
