---
name: a11y-code-scan
description: "Use when asked to audit, review or check accessibility, WCAG or keyboard and screen-reader use in the code of a page, form, dialog or component: missing names and labels, controls a keyboard cannot reach, lost focus, silent errors, wrong ARIA, drag-only actions."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: a11y-code-scan

A page that looks right can be unusable with a keyboard, a screen reader or at 200 % zoom. This page reads the source; `a11y-scan` renders it.

## Run

1. **About 40 files or fewer:** read every component, form, dialog and style file whole and put each § question to it. List every control (button, link, input, clickable
   row) and answer three things for each: what is its name, can Tab reach it, what tells the user its state.
2. **More, with a shell:** `bash scripts/a11y-code-scan.sh <repo-root>` from this skill's folder. Add the project's own icon-button names to `BTN` in it. The lint lane prints
   `NOT-RUN` until the user installs its tools; never install them. **No shell:** search each § for its words; the row reads `checked (manual)`.
3. Read each shared wrapper once (Button, Field, Dialog, Toast). A fault there is one finding with its call sites; a correct one clears them all. A tag with `{...props}` may get
   its name or role from the caller: settle it by reading a caller.

A hit is a fault when a route shows the component, a real person meets it, and no native element, dialog library (Radix, React Aria, Headless UI, Ark, Reka, Bits UI, Angular CDK) or
field wrapper already gives the role, name, focus or keys. Native mobile files are `N/A (not a DOM)`.

Severity: high when it blocks the only way to do something, critical on sign-in, checkout or a delete; one step lower when the same page offers another accessible way.

## Classes

### 1. A control that is not a control (2.1.1, 4.1.2)
Words: `<div onClick`, `<span onClick`, `<li onClick`, `<tr onClick`, `@click` on a div. Tab cannot reach it and Enter does nothing. Safe: a wrapper that only stops propagation, a backdrop
that also closes on Escape, a card that holds a real link to the same place. Fix: `<button type="button">` or `<a href>`. Proof: V87.

### 2. No name, no label (1.1.1, 1.3.1, 3.3.2, 4.1.2, 2.5.3)
Words: a button or link holding only an icon or a sign (`×`, `↩`), `<img` with no `alt`, an `<input>` with only a `placeholder`, a `<label>` with no `htmlFor` that wraps nothing, an id built from label text
(twice on one page: use `useId`). Safe: `alt=""` on decoration, a wrapper that ties the label, a name on the parent of `asChild`. A name that is a translation key must exist in every
language. Proof: role and label query (V88).

### 3. Focus you cannot see (2.4.7)
Words: `outline: none`, `outline-none`, `outline: 0`. Safe: a `:focus-visible` rule, a ring class or a shadow for the same element. Proof: V89, also in forced colours.

### 4. A dialog or overlay that loses focus (2.1.2, 2.4.3)
Words: `role="dialog"`, `aria-modal`, a fixed layer opened by state. Four questions: focus moves in, Tab stays in, Escape closes, focus returns to what opened it. Safe: `<dialog>.showModal()`, a dialog library.
Critical when focus is trapped. Proof: V90.

### 5. A route change nobody hears (2.4.2, 2.4.3, 4.1.3)
Words: `BrowserRouter`, `document.title`, `<title>`. Does each page set its own title, and does focus or an announcement follow a click on a link? Next App Router and SvelteKit announce by themselves; React
Router, Vue Router and Angular do not. Medium; high when every page has the same title. Proof: V92.

### 6. A message nobody hears; an error tied to no input (4.1.3, 3.3.1, 1.3.1)
Words: `{error && <p`, `errors.`, `toast`, `role="status"`, `aria-live`.
- An error with no `aria-describedby` and `aria-invalid` on its input.
- A status region mounted together with its text (`{saved && <div role="status">`): it must be on the page before the message. `role="alert"` is the exception.
- A home-made toast with no live region. Toast libraries have one.

High on forms that matter. Proof: V93.

### 7. Colour alone (1.4.1)
Words: a colour chosen by `?`. Is there also a text, an icon or an underline? Medium. Proof: a grey screenshot.

### 8. Wrong ARIA, wrong order (4.1.2, 1.3.2, 2.4.3)
Words: `tabIndex={1}`, `aria-hidden` on or around something that takes focus, `role="presentation"` on a control, `aria-label` on a plain `div`, `flex-row-reverse`, `order-`. Safe: a mirrored layout. High for hidden focus; else
medium. Proof: axe `aria-hidden-focus`, V94.

### 9. A widget without its keys or state (2.1.1, 4.1.2)
Words: `role="tablist|menu|listbox|combobox|tree|grid|radiogroup"`, `role="switch|checkbox"`. The role promises arrows, Home, End and a changing `aria-selected`, `aria-expanded` or `aria-checked`. High for a menu or combobox; medium for tabs Tab can
reach. Proof: V95.

### 10. Drag only (2.5.7)
Words: `draggable`, `@dnd-kit`, `sortablejs`. Can the same result be reached by clicks? A keyboard sensor does not answer this one. Proof: V96.

### 11. Sign-in and personal fields (3.3.8, 1.3.5, 3.3.7)
Words: `onPaste` with `preventDefault`, `autoComplete="off"` on a password, `type="email"` or `name="phone"` with no `autoComplete`, a CAPTCHA. Safe: staff entering another person's data. Blocked paste is high and proven by source. Proof: V97.

### 12. Media (1.2.2, 1.4.2)
`<video>` with speech and no captions track; sound that starts by itself. Medium. Proof: V98. Movement is `motion-audit`'s (ui-ux) when installed.

### 13. Content on hover (1.4.13)
Words: `onMouseEnter` that opens something, a `TooltipTrigger asChild` around an icon, `span` or badge. It must open on focus, close on Escape and let the pointer move onto it. Safe: a prefetch, a row highlight, text also shown elsewhere. Medium. Proof: V99.

### 14. A change that acts by itself; a time limit (3.2.2, 2.2.1)
Words: `onChange` with `navigate(` or `submit(`, `setTimeout` with sign-out, `http-equiv="refresh"`. Safe: a warning before, or a way to stay. Medium. Proof: V100.

**Also in source, reported by `a11y-scan` §6:** `user-scalable=no`, `<html>` with no `lang`, a locked orientation.

## Report

One line per site, opening with its own `path:line`: the §, the WCAG number, the page, who is stopped, the proof, the fix in the project's own component. A site whose test did not run is still printed as
`Unconfirmed`, with that test. Proofs V87-V104 are in `proof-oracles.md`; what looks wrong and is not, in `precedents/ui.md` § 11-34 and § 102.

Close with all fourteen classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`; then "Automated floor only: no screen reader, zoom or content pass was
done." Never write "accessible" or "compliant".

Never fix by hiding: `aria-hidden` on the control, a lint rule switched off, another invisible focus style.

Neighbours: `i18n-scan` (the language of a name), `routing-scan` §1 (a link with no `href`: one finding, both credited), `ui-state-scan` (ui-ux). `@ux-reviewer` (ui-ux) judges when installed, else `@accessibility-auditor`.
