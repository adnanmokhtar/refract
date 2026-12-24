---
artifact: rule-7-phase-4-6-file-adaptation
purpose: Which pack files need work in Phase 4.6 and which stay as shipped, and the placeholder names it fills. Opened at Phase 4.6 only.
---

# Rule 7: project facts once, blocks where they say something

**The facts live in a few files, filled by hand**: `ai/conventions.md`, `ai/_convention-cheatsheet.md`, `.claude/codebase-profile.md`, and `.claude/templates/snippets/in-this-project.md` in a project that has it. Installed files point there. They do not repeat them.

1. `apply-anchors.sh` gives a block to each file whose own subject is in this code: the place, and the profile section to read. It leaves the rest as shipped. The audit's C2d checks exactly that.
2. By hand, with the skill `apply-pack-adaptation`, only a file that:
   - still has a `<TBD: …>` token (below);
   - gives advice this project does the opposite of, or that failed here: the block says so on top (`CHANGE-anchor-with-warn`);
   - covers a topic the project has a fuller file for: point at it (`LEAVE-with-redirect`), never compete with it;
   - has no use here: `LEAVE-delete`, with the reason.
3. Log one row per file of step 2 in `.claude/_phase-4-6-decisions.md`, and one line with the counts of step 1. No row for a file left as shipped.

Every name in a block comes from this repo's extraction, never from another project's run. The text under the block stays as it was.

How deep, by hand:

| Mode | A block is built from |
|---|---|
| CREATE | The prompt, the chosen stack and the planned layers. No code, so the script finds no subject and writes none |
| ENHANCE | The profile: real classes, their dependents, paths, names |
| REFRESH, UPGRADE | The same, plus what the old setup knew: decisions, corrections, failures |
| REFINE | `phase-4.6-deep.md` |

## `<TBD: …>` names

A pack file must not assume one stack. It names several, or it leaves one of these for Phase 4.6 to fill from `_extracted-codebase.md` and `_extracted-idioms.md`:

| Token | Means | For example |
|---|---|---|
| `<TBD: tab-primitive>` | The tabs component | `<v-tabs>`, `<Tabs>`, `<mat-tab-group>` |
| `<TBD: form-input>` | The bound input | `<v-text-field>`, `<TextField>`, `<input>` |
| `<TBD: form-state-helper>` | The form library | vee-validate, react-hook-form, Reactive Forms |
| `<TBD: store>` | The client store | Pinia, Redux, Zustand, NgRx |
| `<TBD: router-file>` | Where routes are declared | `routes.ts`, `app/`, `+page` |
| `<TBD: iteration-construct>` | A list in a template | `v-for`, `.map()`, `{#each}`, `*ngFor` |
| `<TBD: conditional-construct>` | A condition in a template | `v-if`, `&&`, `{#if}`, `*ngIf` |
| `<TBD: framework-mount-hook>` | Runs once on mount | `onMounted`, `useEffect(…, [])`, `ngOnInit` |
| `<TBD: framework-effect-hook>` | Runs when a value changes | `watch`, `useEffect`, an RxJS pipe |

- `apply-anchors.sh` does not fill these. The skill does.
- No evidence for one: leave it and log `<NOT-DETECTED: …>`.
- A new token needs a row here and a CHANGELOG line.

A pack file that uses them can say so on top:

```markdown
> **STACK-AGNOSTIC**: the syntax here is an example. `/setup-project` Phase 4.6 replaces each `<TBD: …>` with what this project uses.
```
