---
description: "Use when asked to polish, improve or tidy the look of one screen or component with its layout kept: finds where the change belongs (token, shared component or this page), cleans what breaks the design system, offers three variants from real pictures, applies the chosen one, then checks accessibility and states. Not for a wrong layout (/redesign), a new look (/art-direct), a new screen (/add-feature) or a review only (/design-review)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /enhance-ui <description-or-path>

Clean first, then improve, then check. The structure and the visual language stay.

**Arguments:** `--direction="<text>"` · `--scope=<token|wrapper-variant|wrapper-extract|leaf-local>` · `--auto-extract` · `--dry-detect` (print the scope tier and stop) · `--skip-cleanup` · `--skip-iterate` · `--re-detect-only` · `--yes` (nobody to choose) · `--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)).

## Before you start

- **Right command?** "add", "new" → `/add-feature`. "broken", "crash" → `/fix-bug`. "review" → `/design-review`. "redesign", "new layout" → `/redesign`. "only the tokens" → `/align-recheck` when installed, else the `design-token-audit` skill. "generic", "dated" → halt and run the test in [`redesign.md § Phase 1`](redesign.md): finish cannot fix a language. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).
- Halt when: not a frontend; the description matches no file, or a file that is no component; red CI; a working tree that is not clean; no page names the tokens and shared components: `.claude/_extracted-idioms.md`, else `codebase-profile.md` or `ai/conventions.md` (`/setup-project --refine`; what the code lacks, its builder: [`decide-before-change.md`](../../../snippets/decide-before-change.md) § 10).
- **Pictures:** no browser tool is `SKIPPED (no harness)`: clean and check, skip the variants, claim nothing visual. A sign-in page is `RENDER BLOCKED`: halt.

## 1. Scope tier: change it where it lives

Find every other use of the same component or control. Never style one shared thing twice on two pages.

| Tier | When | Change |
|---|---|---|
| `token` | the value is wrong everywhere it is used | the token file |
| `wrapper-variant` | a shared component already owns it (also a shared table or chart) | that component |
| `wrapper-extract` | two or more pages repeat it with no shared component | **halt** with the list; `/add-component`, or `--auto-extract` |
| `leaf-local` | one real use | this page, style only: no markup or script change |

Print `Scope tier: <tier> | duplicate surfaces: N | iterate target: <path>` and the routes that use it. With `--scope`, still print the list, and warn when it disagrees. `--dry-detect` stops here.

Then select the `web` rows of the standards gate that this change fires ([`standards-gate.md`](../../../snippets/standards-gate.md) Step 1).

## 2. Clean

`/align-recheck <target> --class=AL-05,AL-11,AL-12,AL-15,AL-28` when the align pack is installed. Without it, `ui-design-sweep` with verbs 1 to 3, 9 to 13, 15, 16 and 18. Say which ran. Add `ui-state-scan` for missing states and `motion-audit` for motion.

**Three things tokens do not reach, so they are part of the target:** library controls in a filter bar (override their inner classes), charts (colours, grid, labels and tooltip in their own options; a real no-data look), and shared tables.

## 3. Improve

`design-iterate` with the target, `$SCOPE_TIER`, `$DIRECTION`, and `$CONSUMER_ROUTES` for `token` and `wrapper-variant`, so that every route it reaches is in the pictures.

- **Someone is there:** three variants, polished, bolder, minimal; the person picks. You never pick for them: a look is what customers see.
- **Nobody is there:** `$MODE=refine`, and [`ask-policy.md`](../../../snippets/ask-policy.md) § 2 decides: the cleaning stands and the choice waits in the report, or the refined result is applied and listed for approval.
- A markup or option change on a shared component is a technical call (§ 3 of the same page).
- No pick, or `design-iterate` failed: keep the cleaning, report it.

## 4. Check

- Step 2 again on the target and its users, always, even with no variant.
- **`@ux-reviewer`**, which did not make the change: every field labelled, every error spoken, keyboard, contrast, loading, empty and error states. A finding is fixed now, or the run is INCOMPLETE. Its verdict is the evidence for WEB-5 and WEB-8.
- The standards gate, Step 2, with its one review on the working tree. An `UNMET` row is fixed, or the run is INCOMPLETE.
- Tests, types and lint. Numbers only for routes you drew or measured; the rest print `SKIPPED (not rendered)`.
- One line in `ai/_history.md`. More than ten faults cleaned: say the surface drifts.

**Run by `/task`** (`card=`, `record=`): write the record as you go ([`card-run-record.md`](../../../snippets/card-run-record.md)): `run.json` with the scope tier (only `leaf-local` is trivial) and the `dispatch` from `brief.md`; above that, `design.md` (tier, variant, files and shared parts, states kept), read by `@plan-critic` before step 2 writes; and `review.md`. Reviews follow its § 5 at every tier: `code-reviewer`, `test-reviewer` and the reviewer of each area touched, each dispatched with the `run_id`, ending with its `refract/findings/v1` object, stored by `persist-review.sh`. A reviewer not installed is `UNREVIEWED(<axis>)`, and the run is INCOMPLETE. With `resume=1`, add to the record; never rewrite it.

## Output

```
/enhance-ui the sidebar — complete
Scope tier: wrapper-variant · duplicate surfaces: 3 (<path:line> × 3) · target: src/shared/SideNav.vue
Cleaned:   5 (3 raw values → tokens, 1 focus ring, 1 raw button → shared) via /align-recheck
Variants:  A polished · B bolder · C minimal, on 3 routes · picked: C
Check:     0 new · UI review: @ux-reviewer PASS (1 finding, 1 fixed)
Standards gate: …
Diff +18/-34 · commits 6 · pictures .claude/artifacts/design-iterate/<iso>/
Not validated: Orders route not drawn · Risks: 3 routes changed, 2 drawn · Revert: git revert <first>..<last>
```
