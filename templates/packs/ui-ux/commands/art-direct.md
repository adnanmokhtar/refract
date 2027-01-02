---
description: "Invents a new look for a product from its goals: three directions, one approval, then builds the chosen one to finished screens. --studio for premium or award-level. Not for one page's layout (/redesign) or copying a site (/grab-site, /clone-design)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /art-direct <scope>

Decides what the product should look and feel like, then builds it. [`creative-director`](../agents/creative-director.md) owns the concept, the Direction rubric and the floor; this command runs the chain.

A decided direction into tokens → `design-system-architect`. One more theme → `/add-theme-variant`. A URL is ignored here. "Generic" or "dated" fits both this and `/redesign`: step 1 decides. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

## Arguments

- `<scope>`: a route, a feature or `the whole product`. It bounds design and build.
- `--evolve` (default): keep the brand, re-compose and out-class today's design. `--reimagine`: a new world from the goals. `--studio`: § Studio lane.
- `--yes`: no approval stop. `--plan`: stop at the brief, in `.claude/plans/` ([`plan-flag.md`](../../../snippets/plan-flag.md)).
- `--direction="<seed>"`, `--surfaces=<n>`, `--render` / `--no-render`.
- `--canvas`: show the three directions as wireframes with `design-canvas`. Structure is being chosen, so structure is drawn. Option B stays Option B in every redraw.

## Before you start

Halt when: no user interface in the repo; the working tree is not clean (not under `--plan`; never `git stash`); `--reimagine` with no `ai/project-goals.md` or `ai/users-and-personas.md` (`/setup-project --refine`, or `--evolve`). Screens behind a sign-in need a session (`visual-check`): a picture of the sign-in page is `RENDER BLOCKED`, halt. No browser at all is `SKIPPED (no harness)`: build, and claim nothing visual.

## Flow

1. **Frame.** For an unclear ask, run [`redesign.md § Phase 1`](redesign.md), the language-or-composition test, and print the verdict. `composition`: route to `/redesign`.
2. **Diagnose.** First save `before-*.png` of every surface in scope to `.claude/artifacts/art-direct/<iso>/`. Then the redlines. If every lens is already strong: stop, recommend `/polish`.
3. **Diverge.** Three directions that pass the divergence check.
4. **Decide.** Check each against real, long, empty and mirrored content and the floor; render one to three key screens with `design-iterate`; score; recommend one with what it gives up.
   **It may go to the build only if:** one loud move is named; beside the before picture it wins on hierarchy, modern register, distinctiveness, craft and appeal; and grouping, order or structure changed. Otherwise it is a restyle: `/enhance-ui`, or a bolder direction. With no picture print `before→after: NOT verified (no harness)`; the other two still bind.
5. **Gate** (below).
6. **Codify:** `design-system-architect` turns the Encodability Table into tokens and primitives, in the token files **and** in `.claude/_extracted-idioms.md`, committed before the next step. Else `/redesign` rebuilds toward the old look.
7. **Build:** `/redesign` on each surface, one commit each, with its page gate relaxed. Surfaces beyond `--surfaces` are listed as remaining. A surface that cannot be rebuilt cleanly is discarded whole, the finished ones stay, and you stop with what is done and pending.
8. **Finish:** `/polish`, then the build checks, then the report.

## The gate

One stop: approve, adjust, pick another direction, or switch mode. A person who leaves the look to you (`askPolicy.design: judges`) gets [`choose-a-design.md`](../references/choose-a-design.md) here: the judges pick, they approve the one. Always print the mode and what it can reach. When the redlines say generic, timid, dated or logo-swappable and no mode was given, **recommend `--reimagine`** in plain words; never ship a quiet `evolve` to someone who needs a new identity, and never switch without them. `--yes` prints that line too.

After it the build asks only one thing: **keep, move or drop**, when a feature has no home. `--yes` keeps it and lists it. Nothing is dropped in silence.

## Build checks

Those of [`redesign.md § Phase 6`](redesign.md) (parity, coverage, no raw key, better than before), repeated on the whole scope, `ux-reviewer` confirming the floor on each surface. `INCOMPLETE — <dimension> not beaten`, or `INCOMPLETE — re-paint only, layout unchanged`. A shared table or card restyled in the system: say how many pages change. Then the standards gate ([`standards-gate.md`](../../../snippets/standards-gate.md)), its line in the output.

## Studio lane

For an ask to impress: `--studio`, or words such as "premium", "award-level", "wow", "like a top studio", in any language. Print `lane: studio (the ask names impression)` first, so the person can stop it. Clean and accessible is the floor there, not the result.

Follow [`studio-process.md`](../references/studio-process.md) in order; its strategy brief stands in for missing goals. Files go to `.claude/artifacts/art-direct/<iso>/studio/`.

- The gate approves the moodboard. `--plan` stops there.
- Exit: Design, Creativity, Usability and Content all at least 8 **and** "impress the target executive? yes" **and** "top studio? yes". At most 3 rounds. Below the bar after round 3: say so and list what is open; never relabel it. A round where the critic saw your reasoning is void.
- A `design-score` total is never proof of impression.
- With a current surface, it must also beat it. With no frontend repo (a site delivered as files) write a standalone page to a folder: the one exception to "no user interface, halt".

## Rules

- A direction drawn before step 6 is an `independent` canvas; `/redesign --from-canvas` refuses it ([`redesign.md § Phase 4.5`](redesign.md)). Redraw it with `$SOURCE=system` after step 6. Never edit the label.
- `--reimagine` with no bounded migration: stage it with aliases for a release, or propose `--evolve`.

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
