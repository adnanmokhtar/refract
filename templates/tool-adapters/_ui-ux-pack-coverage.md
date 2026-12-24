# The ui-ux pack in each tool

Open this page when a project has the ui-ux pack and another tool than Claude Code. How that tool names a command or skill is on its own page; what a tool without agents or skills does is in [`_orchestration-sync.md`](_orchestration-sync.md).

## Copy all of it

| Part | What |
|---|---|
| Rule and references | `rules/ui-principles.md` and the pack's `references/` |
| Commands | all 12 in `templates/packs/ui-ux/commands/`. Which one to use: `ui-sweep.md` § The ui-ux command map |
| Skills, with everything in their folders | all 10 in `templates/packs/ui-ux/skills/`. `state-matrix` needs its `state-matrix-lint.py` |
| Agents | `creative-director`, `design-system-architect`, `design-system-guardian`, `theme-specialist`, `ui-designer`, `ux-designer`, `ux-reviewer` |
| `/grab-site`'s script | `.claude/scripts/grab-site.py`, copied byte for byte. It needs only `python3` |

The fixes use the 19 names in the `ui-design-sweep` skill. Do not add one or rename one.

## What the tool needs

- **A browser it can drive** (Playwright). Without one, `/ui-sweep`, `/ui-audit`, `/ui-crawl` and `/clone-design` on an address stop and say so. The person can give screenshots where the command takes them.
- `.claude/_extracted-idioms.md` with the project's tokens, shared components, kinds of page and widths. Missing: `/setup-project --refine`.
- A frontend. On a backend-only repo these commands stop.

## Where each command stops

Copy these exactly. They are the easiest thing to get wrong, because the commands look alike.

| Command | Stop |
|---|---|
| `/redesign`, `/art-direct` | shows the proposal and **waits for approval before any code** |
| `/design-first` | always asks one question: inside our design system, or free of it. It writes nothing |
| `/ui-audit` | never waits for approval; each surface is one commit. It has its own list of halts: keep it |
| `/ui-sweep` | stops between phases |
| `/add-theme-variant` | writes only in the new theme's folder, plus one line that registers it. Anything else: stop |
| `/clone-design` | a bot wall, sign-in or blank page: `CAPTURE BLOCKED`. Never guess a design it did not see |
| `/grab-site` | stops at a wall. Never uses a browser's name, solves a challenge or ignores `robots.txt` |

## What must not get lost

- **No picture, no score.** `design-score` scores a rendered screen only. A score that could have been written without looking comes back `RESCORE-REQUIRED`.
- A page that did not open is `BLOCKED` or `SKIPPED`, never clean. A sign-in page is not the page.
- `/redesign` keeps every feature of the old page and must score better than it.
- `/ui-crawl`, then `/ui-crawl-fix`, then crawl again. Faults are fixed once, in the shared component. The findings file is `ai/audits/ui-crawl-findings.json`, the setup `tests/crawl/`.
- `/ui-sweep` is not `/align` with a filter: it has its own measures, saved pictures and HTML report. A tool that cannot write HTML writes the same report in markdown. Its state is in `ai/ui-sweep/`.
- `design-canvas` writes only in `ai/design/canvas/`, never in product code.
- `ux-designer` writes; `ux-reviewer` judges. The one that wrote does not judge.
