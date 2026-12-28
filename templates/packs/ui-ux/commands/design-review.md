---
description: "Audits a screen, form, component or UI change for accessibility, missing states, UX and design-system faults before launch or merge, each with path:line. Changes no code. Not for opening every route in a browser (/ui-crawl)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /design-review [path|screenshot]

A read-only audit: what will a real person hit on this screen? **This page holds every class; open another only where it says so.**

## 1. Scope and readers

Scope is the path, else the UI files of `git diff --name-only`, else the UI roots. No UI files and no screenshot: say so and stop. A screenshot alone shows looks only: say "DOM-blind for a11y". Read `.claude/skills/screens-facts/SKILL.md` first when it exists; for a diff, open the untouched files that `git diff <base> | python3 .claude/scripts/other-readers.py -` names.

- **About 60 source files or fewer: you read alone.** No helper, no detector skill. Read every file whole, once, hooks, API client, messages, tokens, stories, tests and `ai/design/` too.
- **Larger:** run the scripts of `a11y-quick-check`, `ui-state-scan`, `design-token-audit`, `motion-audit` and, with charts, `chart-encoding-audit` (`bash <skill folder>/scripts/<skill>.sh <root>`), `design-token-audit/scripts/contrast.py` and the `state-matrix` lint (`--repo=.`); answer every row they print. Then split the FILES, not the classes, among at most 4 helpers (`ux-reviewer`, `design-system-guardian`), each with § 2. You refute and merge.

**Read freely first:** write down everything wrong you see for the person using the screen. § 2 only adds what you missed.

## 2. The questions

List every field, every message shown after an action, every read and every write. Answer for **each item on its list**, never for a sample. Mark each line below `found` or `looked, none`.

**Every field and control**
- Name: a `<label for>` that matches its `id`, a wrapping label, `aria-label` or `aria-labelledby`? A placeholder, a nearby heading or an unlinked caption is not a name. Search boxes, selects and filters too.
- Icon-only or symbol-only control with no name; a name that lacks the visible text; an image with no `alt`.
- A click on `div`, `span`, `li` or `tr` with no keyboard path to the same action; focus outline removed; positive `tabindex`; `aria-hidden` on something focusable.
- Target under 24×24 px and crowded. Drag as the only pointer path (a keyboard sensor is no answer).
- Paste blocked at sign-in, `autocomplete="off"` on a credential, a split code that refuses a paste; the user's own email, phone or address with no `autocomplete`; a field that navigates or submits on change.

**Every message**
- Spoken? It needs `role="alert"`, or a `role="status"` / `aria-live` region that is in the page **before** the text arrives. A polite region mounted together with its text is a finding.
- Field error: does the field carry `aria-invalid` and point to the text with `aria-describedby`? Being near it, or red, is not a link.
- Validation on the first keystroke; a server's field errors shown only as a toast; status by colour alone.

**Dialogs, drawers, menus, tabs**
- Focus moves in, Tab stays in, Escape closes, focus returns to the opener. Which of the four is missing?
- `tablist`, `menu`, `listbox`, `combobox`, `radiogroup`: arrow keys, and a selected or expanded state that changes? Hover content: also on focus, closed by Escape?

**Every read**
- Waiting: a loader, not the empty state? Does it end (timeout, offline pause)?
- Empty: words and an action? "Nothing yet" told apart from "nothing matches"?
- Failed: an error, not an empty list, zero or endless loader (`catch` to `[]`, `data ?? []`, state fields never read)? A retry or a way back? An error boundary on the route?
- 403: its own words and no retry? Compare siblings behind the same gate: one that offers "Try again" where another tells the 403 apart is a finding. 401: back to sign-in with the return path? A missing record: "not found"?
- One failing part blanking the whole page (`Promise.all`); a refetch that wipes the rows, or fails in silence over old ones; offline unsaid.

**Every write**
- Can it be sent twice? The control must be **disabled** for the whole chain; a changed label or spinner is not enough. Does Enter resubmit?
- On failure: told, inputs kept, optimistic change rolled back? Offline: kept or refused in plain sight?
- Delete or irreversible with no confirmation or undo; a long form with no guard before leaving.

**Routes, layout, text**
- `lang` and `dir` on `<html>`, zoom not blocked, a title per route, skip link, one `main`? In a client router with no announcer, does focus move after navigation? A sticky bar over the focused control?
- 320 px: sideways scroll outside a table, long names cut with no way to read them? Text cut or overlapping in a stored screenshot? With an RTL locale: `left`/`right`, `ml-`/`pr-`, arrows that do not flip?

**Styles and components**
- A raw colour, size, `z-index` or default-palette class (`bg-blue-600`) where a token for that role exists? Name the token.
- A text and background pair below 4.5:1 (3:1 for large text and control edges), in **each** theme? Compute and print the ratio. A dark theme that misses a token?
- A hand-built copy of a component the system exports; a token nothing reads.

**Motion and media**
- Moves by itself for over 5 s with no pause; scroll, parallax or JavaScript motion with no reduced-motion branch (a CSS reset does not stop JavaScript); `transition: all`, an animated `width`, `height` or `top`; over 400 ms on a frequent action; a loop that goes on after the data came; video with no captions.

**Charts**
- Bars or areas not from zero; size mapped to radius; two value axes; a gap joined or drawn as 0; series told apart by colour alone or under 3:1; no unit; values only on hover; no text alternative.

**Checks and design files**
- An a11y test or story with a rule disabled, `test: 'todo'`, or no `wcag22aa` tag. (Contrast off in jsdom is right.)
- A `## State matrix`: a row per surface for loading, empty, error, partial, permission, offline and stale, and for each write, delete, form and detail page; a real reason on each `n-a`; a test that exists behind each proof.

## 3. Refute each candidate

Drop it when you can cite the line that answers it:
- a shared wrapper, headless library (Radix, React Aria, Headless UI, CDK) or native element (`showModal()`, `<details>`, `required`) already does it;
- a toast library with its own live region (sonner, react-hot-toast) speaks the message;
- the parent, child, layout or boundary renders the state;
- the exception is allowed: disabled controls and logos for contrast, inline links for size, a table in its own scroller, `alt=""` on decoration, muted video of 5 s or less, a saved draft in place of a leave guard;
- it is a token definition, a story, generated code, or colour the user chose.

More: [`precedents/ui.md`](../../../snippets/precedents/ui.md). AAA and 44 px targets are house rules.

**Finding:** the source shows the fault and a reachable screen shows it to a person. **Unconfirmed:** one link needs a render or an API answer; name the test that settles it. Never drop a real one for lack of a browser.

## 4. Report

**Every** confirmed finding, worst first, never the top ones or a count. One line each, opening with its own `path:line`: the faulty line itself (the input, the handler, the branch), never the function's first line or the caller.

```
1. src/checkout/Pay.tsx:41 — double submit · the button changes its label while pending but stays enabled; a second click pays twice.
   Fix: disabled={isPending}. Verify: two clicks on a held request send one.
```

- Different fixes are different lines; one wrapper fault is one line with its call sites counted. Cleared code gets no row and no path, only a count.
- Then `Anything else wrong that no question named:` and its rows, `Verification: N candidates → a findings · b unconfirmed · c refuted`, the classes with none found, and `Human pass NOT RUN: screen reader, keyboard walk, zoom`. Never print "accessible" or "compliant".
- End with `## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, numbered, each with Fix and Verify, then re-run ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). To fix: `/enhance-ui`, `/align` for an existing token, `/redesign` for structure.
- Save to `ai/audits/<YYYYMMDD>-design.md` when `ai/` exists.
