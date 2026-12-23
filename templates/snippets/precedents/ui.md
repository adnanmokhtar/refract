# Precedents: UI (accessibility, states, rendering, client data, routing, i18n, tokens, motion, charts)

The verifier opens this for a UI candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Accessibility and UI states. Search: [`seo.md`](seo.md). Native apps: [`mobile.md`](mobile.md). A match
makes the candidate **Hardening** when shown with a `file:line` or a render; the **Flips** evidence brings it back. Numbers are stable.

## The claim, restated

- **Accessibility:** on **[route and state]**, a **[keyboard / screen-reader / zoom]** user meets **[the control]**, which fails **WCAG 2.2 [n.n.n, A or AA]**
  because **[what is observed]**, proven by **[axe rule, keyboard path or role query]**.
- **State:** when **[the request]** answers **[pending, `[]`, 500, 403, offline]**, the screen shows **[blank, crash, endless spinner]**.
- **Rendering or data:** **[the interaction]** makes **[file:line]** produce **[the wrong row, a leak, old data]**.

What the source shows fully (`user-scalable=no`, no `alt`, blocked paste) needs only the line and its route. The rest needs a run, or is Unconfirmed.

## Do not post

1. **Lines the diff did not touch.** 2. **What the a11y linter fails in CI.** 3. **Advice with no failing criterion** (`prefer-tag-over-role`). 4. **AAA or a house rule as AA:** 44 px is the house's, 24 px is AA.
5. **Wording of alt text or headings.** 6. **Guesses about screen readers.** 7. **Security** and 8. **performance** classes. 9. **One wrapper is one finding.** 10. **Generated, vendored, story code.**

## Accessibility

11. **`alt=""` on decoration** is right. Flips: it is a link's only content. 12. **Headless libraries own role and keys** (Radix, React Aria, CDK). Flips: `asChild` onto a `div`, swallowed keys.
13. **Native elements need no ARIA.** Flips: `dialog.show()` as a modal, focus not returned. 14. **A field wrapper that wires label and error** clears its users. 15. **Focus kept in a modal** is required.
16. **Backdrop click** is fine with Escape and a close button. 17. **A clickable row with a real link inside** is fine. 18. **`outline: none` with a visible ring** passes.
19. **Disabled controls and logos** are exempt from contrast; placeholders are not. 20. **Links in a sentence** are exempt from target size. 21. **Tables and maps may scroll sideways** in their own box.
22. **`tabindex` -1 and 0** are fine; only positive is the fault. 23. **`autoFocus` in a dialog** is fine. 24. **`aria-label` on a landmark** is right; on a `div` ask axe. 25. **`role="alert"` inserted with its text** is low; a `status` region inserted with its text is the fault.
26. **Toast libraries** announce for themselves. 27. **Route changes are announced by Next App Router and SvelteKit;** Nuxt when its announcer is placed; React Router, Vue Router, Angular do not. Flips: titles missing or the same.
28. **RTL reversal** is no focus fault. 29. **Native validation** satisfies 3.3.1. 30. **`autocomplete` is only for the user's own data.** 31. **Passkeys and magic links** pass 3.3.8. 32. **Muted autoplay under 5 s** passes.
33. **Hover that only prefetches** is fine. 34. **A click listener over real buttons** is fine.

## States and client data

35. **Suspense hooks** need both boundaries. 36. **Follow the import** before calling a state missing. 37. **`useOptimistic`, SWR, Apollo roll back alone;** a cache write with no restore is the fault.
38. **Query defaults are a choice.** Flips: a 403 or 404 retried behind a spinner. 39. **Repeatable submits** are no double submit. 40. **Undo replaces confirm.** 41. **An SPA answers 200 for unknown paths:** check the content.

## Rendering and presentation

42. **`key={index}` on a fixed list** is fine. 43. **`Date` in an effect** is no hydration fault. 44. **`suppressHydrationWarning` on a leaf** is fine. 45. **An extension's hydration error** is not the app's.
46. **VueUse, `async` pipe, `takeUntilDestroyed`** clean up. 47. **A clipped logo under pseudo-locale** is fine. 48. **Physical CSS under `[dir=rtl]`** is the mirroring.

## Versions

49. **axe runs `target-size` only with the `wcag22aa` tag.** 50. **`@axe-core/playwright` calls overwrite each other:** a wrong chain is a disabled gate. 51. **Lighthouse 100 is not axe clean.**
52. **Lint presets omit rules** (`no-aria-hidden-on-focusable`, labels). 53. **jsx-a11y stops at ESLint 9.** 54. **Svelte 5 codes use underscores;** old ignores do nothing. 55. **Tailwind 4 `outline-hidden`** is the safe reset.
56. **Playwright dropped `page.accessibility`.** 57. **iOS ignores `user-scalable=no`; Android does not:** it stands. 58. **A clean automated run is a floor,** never "accessible".

## State, data, routing, i18n rows

59. **A permission hook with a safe default** needs no loading state. 60. **`catch` to null then a message** is handled. 61. **A refetch spinner beside data** is right. 62. **Live password strength** is meant. 63. **Router loaders drop stale navigations.**
64. **Keyed caches are race-safe.** 65. **A key built from the whole params** is complete. Flips: the fetch reads what the key lacks. 66. **A dependent read is no waterfall.** 67. **Writes that change no view** need no invalidation.
68. **`queryClient.clear()` at sign-out** clears that half only. 69. **Polling pauses in the background.**
70. **A button that works, then navigates.** 71. **Dialog search or personal filters** stay out of the URL. 72. **A checked param.** 73. **Built-in 404s.** 74. **A guard with a fallback until the session is known.** 75. **`switchMap`.**
76. **One language, no i18n rows.** 77. **Not copy:** code, brands, units, data, format examples, developer text. 78. **Machine formats.** 79. **A project `formatMoney`** clears its callers. 80. **Icons that must not mirror** (play, clock, check).
81. **Server messages by `Accept-Language`** are fine. 82. **SwiftUI `Text("x")` is localized.** 83. **LTR charts in RTL** are meant.

## Tokens, motion, charts, measurement

84. **Token definitions.** 85. **SVG, email, print, manifest literals.** 86. **Colours that are data.** 87. **`bg-[var(--x)]`.** 88. **Computed layout.** 89. **Native hosts inside the system.** 90. **`!important` in the reduced-motion reset and `.sr-only`.**
91. **The reset itself.** 92. **The autofill trick.** 93. **Toast duration.** 94. **A spinner.** 95. **The accordion's height,** once at the primitive.
96. **A zoomed line axis that prints its range;** bars start at zero. 97. **A real zero;** a missing reading drawn as zero is the fault.
98. **A box with its parent's fill** is no surface. 99. **Heights across control kinds** differ. 100. **Controls in different regions** are no row. 101. **Under 2 px.**

## From a real app

102. **`<Button asChild aria-label>` names the link inside.** Flips: the parent has no name, or omits the visible text. 103. **A rate over nothing is missing, not 0%;** a sum over nothing is a true zero.
104. **`emptyMessage=` on a shared table** is the empty state. 105. **A button whose `pending` disables it** answers double submit: read it once.
106. **An empty string in one language among parts of one sentence** is word order. Flips: the parts are not shown together. 107. **A placeholder shown as text** may differ by language. Flips: a caller passes a value.

## Do not dismiss with

"axe is clean" (it has no rule for keyboard operation, focus order or live regions) · "it is a spinner" (does it end on an error?) · "the error is red" (colour alone, and is it announced?) ·
"nobody uses a keyboard here" · "the API never fails".
