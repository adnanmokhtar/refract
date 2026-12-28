---
name: design-token-audit
description: "Finds hard-coded colours, sizes and layers, default-palette classes and hand-built copies of shared components where the design system has its own, and says whether each swap is safe. For a release, a rebrand or a dark theme."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: design-token-audit

A hard-coded value looks right on the day it lands and stays the same when the theme or brand changes. **This detects, it does not edit.** Name only declared tokens, with their `file:line`. No token holds it: say "designer decision".

A candidate is a finding when all four hold: **a catalog exists** that this value bypasses, or an export that this markup rebuilds (no catalog: `[report-flagged]`, never a finding); **it renders** on a route, screen or layout; **it is not a definition or an exempt context** (§ Safe); **the trace holds:** the literal, the token's definition, the route that draws it. Drift at scale, a theme miss and every §6 behaviour claim need § Proof.

## Run

1. `bash scripts/design-token-audit.sh <root>`: one `== §N` group per class. Empty means searched; `NOT-RUN` does not.
2. `python3 -I scripts/token-map.py <root> --scan`: classifies each literal (§ The swap trap). `python3 -I scripts/contrast.py <root>`: the text and background token pairs under 4.5:1, in every theme.
3. Resolve the catalog once, first: tokens, semantic layer, exports of the system's folder, deprecated exports. Your styling lane is a row in [`references/lanes.md`](references/lanes.md), which also lists the lint rules.
4. 60 files or fewer: read every stylesheet and component whole first, then use the hits. More: group by value and file family, themed colours first, then main routes; leave the rest as `Live, unreviewed (k groups / n hits)`.

## Classes

| § | A finding when | Default |
|---|---|---|
| 1 | A drawn colour literal bypasses a token, or a value with no token repeats 3 times | medium; high on a themed surface or in a diff |
| 2 | A Tailwind arbitrary value (`-[#`, `p-[13px]`) sits on a token axis that has a step for it | medium |
| 3 | A constant design value is set inline. Dynamic geometry is fine | medium |
| 4 | A layer number where a layer token exists, or two overlays order wrongly | low; medium when one hides another |
| 5 | `!important` (`!mt-2`, `mt-2!`) overrides a token or a theme | low |
| 6 | The system exports this component, its API covers the use, and the copy differs in look or behaviour (focus trap, Escape, focus return, busy state) | high |
| 7 | A deprecated export or class with a replacement is still drawn | medium |
| 8 | A fixed role is painted from the default palette (`bg-blue-600`, `text-red-500`) while a semantic token for it exists | medium |
| 8b | The same with a primitive token (`var(--blue-500)`) that a semantic one aliases (AL-08). Needs a rule that mandates the semantic tier; without one it is a split for `convention-oracle` § 2 | medium |
| 9 | No `var()`, utility, script or outside build reads a declared token. Map token to utility first: `--color-brand` is `bg-brand`, `--z-index-x` is `z-x`, `w-(--x)` | low |
| 10 | Spacing, type, radius or shadow is off the scale | medium |

One step lower in old code. Never critical.

## Safe, drop it

- Definitions: token files, `@theme`, DTCG JSON, a Tailwind config, the system's own primitives.
- Contexts that must hold literals: illustrations, logos, emails, print and receipt templates, web-manifest `theme_color`, third-party overrides, a canvas chart that cannot read a variable.
- Data: a colour a person chose, a swatch list, an order number like `#1234`.
- A token through other syntax: `bg-[var(--brand)]`, `bg-(--brand)`, `style={{ '--progress': x }}`.
- Layout: `calc()`, `grid-cols-[1fr_auto]`, `max-h-[88vh]`, a percentage, a virtual row's `top`, `0`, `1px`.
- `asChild`, `Slot` and headless hosts. The reduced-motion reset and `.sr-only` for `!important`. A small `z-index` inside its own stacking context.

More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 1–10, 19, 84–90.

## The swap trap

The nearest token is not a safe swap. `token-map.py <root> --lookup=<value> --prop=<css prop>` answers:

- **`EXACT`** with `eq=yes`: one token of the same family, equal in every theme. The only mechanical swap; `/align` closes it.
- **`NEAREST`**: pixels change. Flag it. `xfam=` names an equal token of another family, which is never a match.
- **`NONE`**: the family has no token. **`EXEMPT`**: not covered by design.

`--resolve=<token>` prints a token's value per theme, `--names` all tokens. No Python: compare by hand.

**Every colour swap:** find the role (text 4.5:1, large text and control edges 3:1, decoration none), compute the ratio in **every** theme (`python3 -I scripts/contrast.py --pair <fg> <bg>`), and call it auto-fixable only when each passes. `#767676` on white passes at 4.54:1; `#7a7a7a` fails at 4.29:1. A spacing swap on a control re-checks its target size.

## Proof

A literal with its token and route named is a static fact. At scale run the conformance helper in [`references/proof.md`](references/proof.md) per route and theme: an element whose colour stays the same in both themes while its token changes is the strongest evidence. §6: the same keyboard path on the copy and on the system component. §4: `document.elementFromPoint` at the overlay's centre. The fix must also hold for hover, focus and disabled.

## Route the fix

Equal token: `/align`. No token or nearest only: `ui-design-sweep` verb 2, by `/polish` or `/enhance-ui`. One wrapper for all (§6): `/unify-surfaces`. Version bump: `/upgrade-dep`. Contrast as a failure: `a11y-scan` §3 when installed, else report it here. Theme parity: `@theme-specialist`.

## Output

```
design-token-audit · lanes: tailwind 4 (@theme, theme.css:37) · system: src/shared/ui · 252 tokens · light, dark
1. src/billing/InvoiceList.tsx:42  [report-with-fix]  high
   §1 colour literal: '#d92d20' equals --color-danger (tokens.css:9); /orders stays light red in dark.
   Fix: var(--color-danger) · contrast 4.9:1 light, 5.6:1 dark → auto-fixable.
Verification: 61 candidates → 2 findings · 1 unconfirmed · 9 hardening · 0 pre-existing · 49 refuted
Swap safety: 1 colour swap computed · 0 manual
Class coverage: §1 checked (k hits → m findings) · … · §2 N/A (no Tailwind)
```

- `[report-with-fix]` or `[report-flagged]` with the open link and its probe. All ten classes appear: `checked`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed`. List **every** row before any total.
- Refute in a second pass ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 4, § 10); run alone, tag rows `self-verified`. Save to `ai/audits/design-tokens-<date>.md`.
