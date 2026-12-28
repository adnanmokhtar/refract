# Frontend pack: stack assumption

This pack assumes a component framework with reactive state (Vue 3, React 18–19, Svelte 5, Angular 17–22, Nuxt 3–4, Next 14–16, SvelteKit 2–3; majors on npm 2026-12-28), TypeScript, a shared-component layer the project owns, hooks or composables, locale files per module, and one HTTP client with an interceptor.

## Inline examples in this pack

Names in this pack's examples are illustrations. Substitute your stack's equivalents:

| Vue 3 + PrimeVue | React + MUI/shadcn | Svelte + SvelteKit | Angular |
|---|---|---|---|
| `computed()` | a value computed while drawing | `$derived` | `computed()` |
| `onActivated()` (KeepAlive) | route revisit handler | `+page.ts` `load` | route reuse strategy |
| Composable (`useX()`) | Custom hook (`useX`) | Reusable function | Service / signal |
| `<BaseModal>` | `<AppModal>` | `<Modal>` | `<app-modal>` |
| `<FormField label>` | `<Field name>` | `<FormField>` | `<app-form-field>` |
| `useLanguages().buildEmptyTranslations()` | `useI18n` helper | `i18n` store | `TranslateService` |
| `apiClient` (axios + interceptors) | `apiClient` (fetch wrapper) | `apiClient` | `HttpClient` interceptor |

## Where stack-specific names live

- The project's `_extracted-idioms.md` (per-project, populated by `/setup-project --refine`): the one source for the wrapper, hook, util and class names this project uses.
- The project's `ai/migration/_v2-anchors.md`: wrapper-vs-raw map, layering rules, lifecycle anchors.
- `scripts/validate-migration-artifacts.sh § check_v2_structure`: fingerprint set keyed by `PROJECT_KIND`.

A stack with no fingerprint set (Solid, Qwik, Lit): the universal rules apply and the anti-pattern fingerprints are inactive, until a `PROJECT_KIND` case is added to the validator and a `frontend/by-stack/<stack>/` folder here.
