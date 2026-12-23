---
artifact: rule-7-phase-4-6-file-adaptation
purpose: What may never be skipped when pack files are fitted to a project (Phase 4.6), and the placeholder names it fills. Opened at Phase 4.6 only.
---

# Rule 7: Phase 4.6 is never skipped

A pack file arrives generic. A generic file that ships unread sends the next agent after classes this project does not have.

How it is done is in the skill `apply-pack-adaptation`: study each file, decide one action, act, log it. This page holds what the skill may not bend.

- It runs in **every** mode, for **every** file that Phases 4.2, 4.4 and 4.4b added. Running short of context is not a reason: stop and say how many files are left.
- Each file gets its own decision. One block pasted on top of all of them is not a decision.
- The project has a fuller file of its own on the topic: point at it (`LEAVE-with-redirect`). Never compete with it.
- The pack's advice failed here before, or this project does the opposite: the block says so on top (`CHANGE-anchor-with-warn`).
- Every name in a block comes from this repo's extraction. Never from another project's run.
- The text under the block stays as it was.

How deep:

| Mode | The block is built from |
|---|---|
| CREATE | The prompt, the chosen stack and the planned layers, in 5 to 10 lines. What is not known yet is `_TBD: fill in when code exists_`. A thin block still beats none: it fixes the starting point |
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
