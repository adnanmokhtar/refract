---
description: "Use when asked for a new visual identity or direction, or to make a product look premium, impressive or award-level: invents three distinct directions from the product's goals, shows and scores them, and after one approval builds the chosen one to finished, committed screens (tokens, pages, finish). Modes: --evolve (default), --reimagine, --studio (one deep concept, independent critic), --plan (design only). Not for one page's layout (/redesign) or copying a site (/grab-site, /clone-design)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /art-direct <scope>

Decides what the product should look and feel like, then builds it. [`creative-director`](../agents/creative-director.md) owns the concept, the Direction rubric and the floor; this command runs the chain.

**Not this command:** one page inside today's look → `/redesign`. Finish → `/enhance-ui`, `/polish`. A decided direction into tokens → `design-system-architect`. A site you admire → `/grab-site`, `/clone-design` (a URL is ignored here). One more theme → `/add-theme-variant`. "Generic" or "dated" fits both this and `/redesign`: step 1 decides. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

## Arguments

- `<scope>`: a route, a feature or `the whole product`. It bounds design and build.
- `--evolve` (default): keep the brand, re-compose and out-class today's design. `--reimagine`: a new world from the goals. `--studio`: § Studio lane.
- `--yes`: no approval stop. `--plan`: stop at the brief, in `.claude/plans/` ([`plan-flag.md`](../../../snippets/plan-flag.md)).
- `--direction="<seed>"`, `--surfaces=<n>`, `--render` / `--no-render`.
- `--canvas`: show the three directions as wireframes with `design-canvas`. Structure is being chosen, so structure is drawn. Option B stays Option B in every redraw.

## Before you start

Halt when: no user interface in the repo; the working tree is not clean (not under `--plan`; never `git stash`); `--reimagine` with no `ai/project-goals.md` or `ai/users-and-personas.md` (`/setup-project --refine`, or `--evolve`). Screens behind a sign-in need a session (`visual-check`): a picture of the sign-in page is `RENDER BLOCKED`, halt. No browser at all is `SKIPPED (no harness)`: build, and claim nothing visual.

## Flow

1. **Frame.** For an unclear ask, run [`redesign.md § Phase 1`](redesign.md), the language-or-composition test. Verdict `composition`: say so and route to `/redesign`. Print the verdict.
2. **Diagnose.** First save `before-*.png` of every surface in scope to `.claude/artifacts/art-direct/<iso>/`. Then the redlines, each with `path:line`. Usability faults go to `ux-reviewer`. If every lens is already strong: stop, recommend `/polish`.
3. **Diverge.** Three directions that pass the divergence check.
4. **Decide.** Check each against real, long, empty and mirrored content and the floor; render one to three key screens with `design-iterate`; score; recommend one with what it gives up.
   **It may go to the build only if:** one loud move is named; beside the before picture it wins on hierarchy, modern register, distinctiveness, craft and appeal; and grouping, order or structure changed. Otherwise it is a restyle: `/enhance-ui`, or a bolder direction. With no picture print `before→after: NOT verified (no harness)`; the other two still bind.
5. **Gate** (below).
6. **Codify:** `design-system-architect` turns the Encodability Table into tokens and primitives, in the token files **and** in `.claude/_extracted-idioms.md`, committed before the next step. Else `/redesign` rebuilds toward the old look.
7. **Build:** `/redesign` on each surface, one commit each, with its page gate relaxed. Surfaces beyond `--surfaces` are listed as remaining. A surface that cannot be rebuilt cleanly is discarded whole, the finished ones stay, and you stop with what is done and pending.
8. **Finish:** `/polish`, then the build checks, then the report.

## The gate

One stop: approve, adjust, pick another direction, or switch mode. Always print the mode and what it can reach. When the redlines say generic, timid, dated or logo-swappable and no mode was given, **recommend `--reimagine`** in plain words; never ship a quiet `evolve` to someone who needs a new identity, and never switch without them. `--yes` prints that line too.

After it the build asks only one thing: **keep, move or drop**, when a feature has no home. `--yes` keeps it and lists it. Nothing is dropped in silence.

## Build checks

[`redesign.md § Phase 6`](redesign.md) runs them per surface; repeat them on the whole scope:

- **Better, not different:** the new picture wins on all five. Else `INCOMPLETE — <dimension> not beaten`. Same layout: `INCOMPLETE — re-paint only, layout unchanged`.
- **Coverage:** list the regions (header, filter bar, cards, charts, tables, side panels, empty and loading). Each is in the new language, seen in the picture. Print `coverage: N/N`. Most often missed:
  - **charts** keep their colours in their own options;
  - **library controls** in the filter bar need overrides of their inner classes;
  - **shared tables and cards** are restyled in the system, with the number of pages that change.
- **Parity:** the list of cards, charts, tables, filters, actions and icons that went in comes out. `--reimagine` changes the form, never the feature set.
- **Text:** each new string exists in every locale file, and no raw key (`STATUS.GROUP_X`) shows on screen. One is a failure.
- **Floor:** `ux-reviewer` confirms it on each surface.
- **Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md), its line in the output.

## Studio lane

For an ask to impress: `--studio`, or words such as "premium", "award-level", "wow", "like a top studio", in any language. Print `lane: studio (the ask names impression)` first, so the person can stop it. Clean and accessible is the floor there, not the result.

Follow [`studio-process.md`](../references/studio-process.md) in order: strategy brief (its written assumptions stand in for missing goals), reference study, **one** concept taken deep with a moodboard, guardrails as measured budgets, an independent critic who sees only the brief and screenshots, owner notes. Files go to `.claude/artifacts/art-direct/<iso>/studio/`.

- The gate approves the moodboard. `--plan` stops there.
- Exit: Design, Creativity, Usability and Content all at least 8 **and** "impress the target executive? yes" **and** "top studio? yes". At most 3 rounds.
- Below the bar after round 3: say so and list what is open. Never relabel it. A round where the critic saw your reasoning is void.
- A `design-score` total is never proof of impression.
- With a current surface, it must also beat it. With no frontend repo (a site delivered as files) write a standalone page to a folder: the one exception to "no user interface, halt".

## Rules

- A direction drawn before step 6 is an `independent` canvas; `/redesign --from-canvas` refuses it ([`redesign.md § Phase 4.5`](redesign.md)). Redraw it with `$SOURCE=system` after step 6. Never edit the label.
- `--reimagine` with no bounded migration: stage it with aliases for a release, or propose `--evolve`.
- Anonymous examples and principle-level references only.

## Output

```
Concept (built — Direction B "<name>"): "<one sentence>" · logo-swap fails (good) · thumbnail identifiable
Designed:  11 redlines · 3 directions (divergence ✓) · mode: …
Approved:  B over A — gives up <x> for <y>
Built:     tokens … · surfaces 4/4 · coverage 7/7 · recompose: <what moved>
vs-before: new wins 5/5, each with what changed | NOT verified (no harness)
rendered:  4 surfaces @ 320/1280 + dark + right-to-left | SKIPPED (no harness)
studio:    r3 8/8/7/7.5 · impress yes · top studio yes · BELOW BAR (usability, content)
Standards gate: … · Commits: 9 · brief: .claude/artifacts/art-direct/<iso>/brief.md
Not validated: … · Risks: … · Revert: git revert <first>..<last>
```
