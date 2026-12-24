---
description: "Use when asked to measure UI and UX quality across a whole frontend and fix it in stages, or before a launch or after a design-system change: token, component and UI-state coverage, visual hierarchy, consistency between pages, three widths, drift from saved pictures, then fixes by user flow with a visual HTML report. Not for one area (/enhance-ui), a fast browser check (/ui-crawl) or a run with no stops (/ui-audit)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /ui-sweep [<phase>]

Numbers, pictures and fixes for the whole project, one user flow at a time. It stops between phases.

## The ui-ux command map

The other commands link here. Start from what you can already say.

| You can say | Command | Writes code |
|---|---|---|
| "I want a design to look at, and I don't know which command" | `/design-first` | no |
| "What is wrong here? Change nothing" | `/design-review` | no |
| "What is broken on every route, in a real browser?" | `/ui-crawl` | no |
| "The crawl found the same few faults a thousand times" | `/ui-crawl-fix` | yes |
| "Measure the whole project and fix it in stages" | `/ui-sweep` | yes |
| "Go through every page and don't ask me" | `/ui-audit` | yes |
| "This surface needs finish. Same layout, same look" | `/enhance-ui` | yes |
| "This surface's layout is wrong. Rebuild it in our look" | `/redesign` | yes |
| "Our look is the problem" | `/art-direct` | yes |
| "Make it impress: premium, award-level" | `/art-direct --studio` | yes |
| "Add one more theme beside the ones we have" | `/add-theme-variant` | yes |
| "Give me that site, with its real files" | `/grab-site` | new folder |
| "Give me that site's design system, without its brand" | `/clone-design` | new folder |

Someone else must approve? The `design-canvas` skill draws the proposal and writes no product code. `/polish` is the global door to the same verbs; `/align` only enforces existing tokens.

- **`/redesign` or `/art-direct`?** Never ask; run [`redesign.md § Phase 1`](redesign.md) and print its verdict.
- **`/grab-site` or `/clone-design`?** A site that looks like the original: grab. A system to restyle: clone.

## Before you start

Frontend only. Halt when: no browser tool (Playwright; the `visual-check` skill when installed); no tokens named in `.claude/_extracted-idioms.md`, else `codebase-profile.md` or `ai/conventions.md` (`/setup-project --refine`; none in the code: `/polish`); red CI; a working tree that is not clean (unless `--allow-dirty`).

**Signed-in screens need a session.** After sign-in open a known page and check the address and a known element. Failed: halt, `RENDER BLOCKED`. Later, a route that lands on the sign-in page or a 403 is `BLOCKED`: never scored, never in a percentage. Print `rendered N / skipped M / blocked K` with reasons.

## The 8 detectors

| # | Detector | Question | Target | Verbs |
|---|---|---|---|---|
| 1 | Visual hierarchy | Is the main action the strongest thing, in the first screen, and alone? Do headings step down? | ≥ 80 of 100 | `normalize-hierarchy` |
| 2 | Component utilization | Of the places a shared component fits, how many use it? | ≥ 90 % | `unify-component`, `extract-pattern` |
| 3 | Token coverage | Per kind (colour, space, type, radius, shadow): places with a token ÷ places with a value (`design-token-audit`) | ≥ 95 % | `consolidate-tokens`, `extract-token` |
| 4 | Cross-surface consistency | Does each list, detail, form and dialog follow the project's own example? No example: skip, and say so | none odd | `normalize-surface` |
| 5 | UI-state coverage | `ui-state-scan` §1 to §3 as a percentage per page and flow | 100 % | `wire-loading-state`, `wire-empty-state`, `wire-error-state` |
| 6 | Responsive matrix | At 360, 768 and 1280: cut content, sideways scroll, main action in view, targets | none | `expand-tap-target`, `unify-cta-placement`; layout collapse goes to `/enhance-ui` |
| 7 | Design-language coherence | One icon set, sizes on the scale, one voice, steady rhythm, motion (`motion-audit`)? | none odd | `apply-type-scale`, `tighten-rhythm`, `simplify-density`, `unify-iconography`, `normalize-motion` |
| 8 | Visual baseline and drift | A picture per route against the last run | under 10 % | none: decided per finding |

Across all: contrast, focus and affordance (`lift-contrast`, `align-focus-ring`, `clarify-affordance`). `ux-reviewer` gives the WCAG verdict.

**Targets:** 24×24 px is AA (2.5.8); 44×44 is the house target (AAA). Report both, never as one number. axe checks 24 px only with the `wcag22aa` tag, and never proves 44.

## UI/UX-specific verb taxonomy

The 19 verbs of `ui-design-sweep`, and no other: `validate-polish-artifacts.sh` rejects any other `closure_verb:`. The skill holds each verb's procedure.

## Flow

1. **Scan:** the detectors, plus a picture per route in `ai/ui-sweep/baseline/<iso>/`. The first sweep must save it.
2. **Measure and record** in `ai/ui-sweep/ledger.md`, apart from align's ledger:

```yaml
- id: U001
  detector: token-coverage
  affected_sites: [src/…/Card.vue:12, …]
  current_coverage: 73%
  target_coverage: 95%
  closure_verb: consolidate-tokens
  flow: foundation
  status: detected
```

3. **Plan by user flow,** because a person meets a flow, not a class: foundation (tokens and components) → sign-in → onboarding → the paths that earn money → dashboard and navigation → the rest. `--plan` stops here.
4. **Fix** one phase, one commit per verb.
5. **Verify:** run the detector again; its number must improve. Take the pictures again; every difference is the fix, or a fault. `--with-iterate` then runs `design-iterate` per page.
6. **Report:** `ai/ui-sweep/report-<date>.html`: three widths per page, scores, coverage against target, pages × surface types, the ten worst, next steps. A line in `ai/_history.md`. Then stop.

A page that stays under 80 because of its structure goes to `/redesign` or `/art-direct`. Drift over 30 % that nobody explained: halt and ask if it was meant.

## Flags

`<phase>` · `--first-run` (5 pages per detector; use it above 500 findings) · `--scope=<path>` · `--detector=<list>` · `--breakpoints=<list>` · `--with-iterate` · `--baseline-only` · `--report-only` · `--allow-dirty` · `--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)).

## Output

Coverage before and after per detector, `rendered N / skipped M / blocked K`, commits, the report's path, the next phase, and the standards gate line ([`standards-gate.md`](../../../snippets/standards-gate.md)). Every finding carries a measured number and its target.
