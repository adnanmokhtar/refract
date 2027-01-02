---
name: design-iterate
kind: skill
pack: ui-ux
description: "Tries variants of something already on screen: two or three styles side by side for a person to pick, or, unattended, render, criticise, fix and render again until it clears the bar. Not a new layout (/redesign) or a new look (/art-direct)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Design Iterate

It improves an approved or existing design. **A design someone handed over is matched, never varied:** drop nothing, add nothing ([`study-before-build.md`](../../../../snippets/study-before-build.md) § 6).

## Inputs

`$TARGET` the file to style · `$SCOPE_TIER` the layer, default `leaf-local` · `$CONSUMER_ROUTES` the screens to shoot when a wrapper or a token changes (absent: the route of `$TARGET`) · `$DIRECTION` (optional): "more minimal" · `$MODE=refine` and `$MAX_REFINE` (default 3) for the loop.

| `$SCOPE_TIER` | May edit |
|---|---|
| `leaf-local` | the style block of `$TARGET` only. **Never** template or script |
| `wrapper-variant` | the wrapper's styles. A template, script or prop change needs a yes, or under `askPolicy` `technical: decide` is made and listed in the end report ([`ask-policy.md`](../../../../snippets/ask-policy.md) § 3) |
| `token` | token values only |
| `wrapper-extract` | not here: halt and return to `/enhance-ui`, which extracts first |

The project's tokens, no raw values. No style leaks outside the layer.

## Pick mode (a person chooses)

1. Shoot the baseline on every consumer route (`visual-check` when installed, else Playwright).
2. Make three variants: **A** closer to today, polished. **B** bolder. **C** minimal. One patch or worktree each, never `git stash`. Three tints of one idea are one variant.
3. Apply one, shoot every route to `.claude/artifacts/design-iterate/<timestamp>/<variant>-<route>.png`, revert, next.
4. Show them side by side, one line of trade-off each, and any new prop a variant needs. Ask: "Pick A, B, C or tune"; with `askPolicy.design: judges`, [`choose-a-design.md`](../../references/choose-a-design.md) picks.
5. Nothing stays applied before a clear go. With nobody there (`midRun: park`), park the step and put the pictures in the end report.
6. Apply the pick and shoot every route again.

## Refine mode (unattended)

1. Apply the approved design and shoot it at each breakpoint, theme and language. Sign in first where needed. A login page or a missing marker is a halt: `RENDER BLOCKED — cannot verify components; establish an authenticated session and re-run`. `SKIPPED (no harness)` is only for no harness at all.
2. **Look at the picture.** Grade each lens of [`redesign.md § Design principles`](../../commands/redesign.md) from the pixels, not the code. Then grade **every** component (buttons, inputs, filter bar, tabs, cards, table parts, badges, chart parts, pagination, the states). Each starts `below-bar` and earns `✓` by type and spacing on the scale, AA colour, real hover, focus and disabled states, and not looking like a library default. One ugly component fails the page.
3. Fix the weakest lens or the worst component, then render again. Each round moves a named item up. Library controls and charts are fixed outside the token file (`ui-design-sweep` § Library controls and charts). When the tier forbids that layer, report a remaining `Δ` and where the fix lives. Never edit outside the tier, never print `✓`.
4. Stop when every targeted lens, motion, modern look and speed are `✓` **and** no component is `below-bar`, or at `$MAX_REFINE`.
5. Return the changes per round. What did not clear is reported as `Δ`.
