---
name: a11y-code-scan
description: "Checks the code of a page, form, dialog or component for accessibility (WCAG): missing names and labels, controls a keyboard cannot reach, lost focus, silent errors, wrong ARIA, drag-only actions. On the running app: a11y-scan."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: a11y-code-scan

A page that looks right can be unusable with a keyboard, a screen reader or at 200 % zoom. This page reads the source; `a11y-scan` renders it.

**About 40 files or fewer:** read every component, form, dialog and style file whole. For every control answer: what is its name, can Tab reach it, what tells the user its state? **More:** `bash scripts/a11y-code-scan.sh <repo-root>` from this skill's folder, with the project's own icon-button names added to `BTN` in it. The lint lane prints `NOT-RUN` until the user installs its tools; never install them. No shell: search by hand and mark the class `checked (manual)`.

Read each shared wrapper once (Button, Field, Dialog, Toast): a fault there is one finding with its call sites. A tag with `{...props}` may get its name or role from the caller: read a caller. A native element, dialog library (Radix, React Aria, Headless UI, Ark, Reka, Bits UI, Angular CDK) or field wrapper that already gives it clears the hit. Native mobile files are `N/A (not a DOM)`.

Severity: high when it blocks the only way to do something, critical on sign-in, checkout or a delete; one step lower when the same page offers another accessible way.

## Classes (the number is the §)

1. **A control that is not a control** (2.1.1, 4.1.2). Safe: a wrapper that only stops propagation, a backdrop that also closes on Escape, a card that holds a real link to the same place. V87.
2. **No name, no label** (1.1.1, 1.3.1, 3.3.2, 4.1.2, 2.5.3). Also a control holding only a sign (`×`, `↩`); an id built from label text, twice on one page; a name that is a key missing in one language. Safe: `alt=""` on decoration, a name on the parent of `asChild`. V88.
3. **Focus you cannot see** (2.4.7). Safe: a ring or shadow on `:focus-visible` for the same element. V89, also in forced colours, where a shadow disappears.
4. **A dialog or overlay that loses focus** (2.1.2, 2.4.3): in, kept, Escape, back to the opener. Critical when trapped. V90.
5. **A route change nobody hears** (2.4.2, 2.4.3, 4.1.3). Next App Router and SvelteKit announce by themselves; React Router, Vue Router and Angular do not. Medium; high when every page has the same title. V92.
6. **A message nobody hears; an error tied to no input** (4.1.3, 3.3.1, 1.3.1). `aria-describedby` and `aria-invalid` on the input. **A status region mounted together with its text** (`{saved && <div role="status">`) is silent: it must be on the page before the message; `role="alert"` is the exception. Toast libraries have a region, home-made ones do not. High on forms that matter. V93.
7. **Colour alone** (1.4.1). Medium. Proof: a grey screenshot.
8. **Wrong ARIA, wrong order** (4.1.2, 1.3.2, 2.4.3): `aria-hidden` on or **around** something that takes focus (high), `role="presentation"` on a control, `aria-label` on a plain `div`, positive `tabIndex`, `flex-row-reverse`, `order-`. Medium. V94.
9. **A widget without its keys or state** (2.1.1, 4.1.2): a role promises arrows, Home, End and a changing `aria-selected`, `aria-expanded` or `aria-checked`. High for a menu or combobox; medium for tabs Tab can reach. V95.
10. **Drag only** (2.5.7): can the same result be reached by clicks? A keyboard sensor does not answer this one. V96.
11. **Sign-in and personal fields** (3.3.8, 1.3.5, 3.3.7). Blocked paste is high and proven by source. Safe: staff entering another person's data. V97.
12. **Media** (1.2.2, 1.4.2). Medium. V98. Movement is `motion-audit`'s (ui-ux) when installed.
13. **Content on hover** (1.4.13), a `TooltipTrigger asChild` around an icon, `span` or badge included: opens on focus, closes on Escape, lets the pointer move onto it. Safe: a prefetch, text also shown elsewhere. Medium. V99.
14. **A change that acts by itself; a time limit** (3.2.2, 2.2.1): `onChange` that navigates or submits, a timed sign-out. Safe: a warning before, or a way to stay. Medium. V100.

`user-scalable=no`, `<html>` with no `lang` and a locked orientation are reported by `a11y-scan` §6.

## Report

One line per site, opening with its own `path:line`: the §, the WCAG number, the page, who is stopped, the proof, the fix in the project's own component. Proof not run: still printed, as `Unconfirmed`, with that test. Proofs V87-V104: `proof-oracles.md`; what looks wrong and is not: `precedents/ui.md` § 11-34, § 102.

Close with all fourteen classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`; then "Automated floor only: no screen reader, zoom or content pass was done." Never write "accessible" or "compliant".

Never fix by hiding: `aria-hidden` on the control, a lint rule switched off, another invisible focus style.

Neighbours: `routing-scan` §1 (a link with no `href`: one finding, both credited), `ui-state-scan` (ui-ux). `@ux-reviewer` (ui-ux) judges when installed, else `@accessibility-auditor`.
