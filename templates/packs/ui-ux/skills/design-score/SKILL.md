---
name: design-score
kind: skill
pack: ui-ux
description: "Grades how one screen looks from its screenshot, lens by lens and component by component: at-bar or below-bar. Refuses a score made from metrics alone. It measures craft; whether it impresses is /art-direct --studio."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: design-score

One picture in, one scorecard out. The easy way to cheat is to build the score from contrast, token and axe numbers and never open the image: a page can pass all of them and still look poor.

**At-bar is not beautiful.** It means done right. Report a total as `hygiene NN/26`, never as quality, and never use it to rank directions. Every scorecard carries `impression: not-measured`; that question goes to the critic loop in [`studio-process.md § Step 5`](../../references/studio-process.md).

## Inputs

| Input | Needed |
|---|---|
| `$RENDER`: a screenshot at one stated size | **Yes. No render, no score: halt.** |
| `$VIEW`: the route **plus** the tab, step, modal or drawer shown | Yes. Six tabs are six views ([more](references/views-and-context.md)) |
| `$RUBRIC`: [`redesign.md § Design principles`](../../commands/redesign.md) | Yes, never a private one |
| Tokens (`_extracted-idioms.md § Tokens`) | Yes: a proposal names a real token |
| `PRODUCT_CONTEXT` ([table](references/views-and-context.md)) | For density, hierarchy and whitespace; absent: those three are `NOT RUN` |
| `$DIRECTION` (`ai/design/direction.md`), `$REFERENCE` (`ai/design/reference/`), wrappers | No; a lens that needs one is `NOT RUN` without it, never graded by taste |
| `$METRICS`: [`screen-numbers.mjs`](scripts/screen-numbers.mjs) (rows, bars, sizes, colours, targets, contrast), axe | Run it when the screen opens in a browser. Evidence for a lens, never the verdict; a missed bar is at best `Δ` |
| `$BASELINE`: the last scorecard of this view | No; gives the change |

## Procedure

1. **Open the picture.** A login page, blank shell or unfinished skeleton is `BLOCKED`.
2. **Read the words first:** raw translation keys, untranslated text, `undefined`, `NaN`, a date in the wrong locale, a placeholder. Grade the **empty** state on purpose: a screen that is right with data and broken without it is broken for every new account.
3. The screen's **job**, its **primary action**, and where the eye goes first, second, third. A path that does not fit the job is the headline finding.
4. **Grade every lens** `✓`, `Δ` or `✗`, each citing something visible. Motion, focus order, keyboard and speed are `NOT RUN` on a still picture.
5. **Grade every component** `at-bar` or `below-bar`: the filter bar first and hardest, then charts.
6. Say which approved surface in `$REFERENCE` it resembles. Do not mark a screen down for doing what `$DIRECTION` asked.
7. **At-bar:** no targeted `✗`, at most two `Δ`, no component `below-bar`.
8. Add the sheet of [`screen-standard.md`](../../references/screen-standard.md): thirteen areas out of 10, each with its evidence. An area under 8 is `below-bar`.
9. Write `ai/ui-audit/scores/<route>/<view>.md` (`index.md` for the default view) beside the picture. No file, no verdict.

**Before returning, ask of each verdict: could I have written this from `$METRICS` without the picture?** If yes for all, return `RESCORE-REQUIRED`. A valid card has at least one verdict only the picture could give.

## Output

```yaml
view: <route> + <tab | step | modal | default>
verdict: at-bar | below-bar | BLOCKED | RESCORE-REQUIRED
job: <one line>
primary_action: <element>
eye_path: { observed: [first, second, third], implied: [...], match: true|false }
lenses:
  - { lens: <name>, verdict: pass | delta | fail | not-run, note: <cites the image> }
components:
  - { component: <name>, verdict: at-bar | below-bar, note: <as drawn> }
delta_vs_baseline: <per lens, when a baseline was given>
impression: not-measured   # hygiene score only
render: <path to the screenshot>
```

What to change is `ui-designer`'s; usability and WCAG are `ux-reviewer`'s.
