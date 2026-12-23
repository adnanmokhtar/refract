# Frontend pack: topic specs (AUTHOR mode)

Schema and meaning: `~/.claude/templates/packs/backend/_topics.md`. No `sections:` list here: an authored file keeps every heading and check of its `fallback:` file, which is the source itself, and writes the project's own names into it.

```yaml
# `i18n-rules` is not named `i18n`: that name is the pattern's, and the consistency gate matches by name only.
- name: ui-architect
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (framework + component layout + state lib + routing) + _extracted-idioms.md (composables/hooks if any)
  fallback: agents/ui-architect.md
  cite_evidence: strict

- name: ui-reviewer
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md + _extracted-idioms.md
  fallback: agents/ui-reviewer.md

- name: accessibility-auditor
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (UI components dir) + ai/runtime if relevant
  fallback: agents/accessibility-auditor.md

- name: i18n-auditor
  kind: agent
  triggers: { i18n_lib_detected: true }
  extracts_from: _extracted-codebase.md (i18n lib + locale files + key convention)
  fallback: agents/i18n-auditor.md

- name: data-flow-auditor
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (state lib + service layer + API client)
  fallback: agents/data-flow-auditor.md

- name: api-contract-sentry
  kind: agent
  triggers: { api_client_detected: true }
  extracts_from: _extracted-codebase.md (API client + DTO mirror) + sibling backend repo if cross-repo
  fallback: agents/api-contract-sentry.md

- name: technical-seo
  kind: agent
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (metadata primitive in use, generateMetadata / useSeoMeta / svelte:head / Meta service / react-helmet / next-seo / shared <Seo>; router; i18n locales) + _extracted-idioms.md (shared SEO component/composable if any)
  fallback: agents/technical-seo.md
  cite_evidence: strict

- name: forms
  kind: pattern
  triggers: { forms_lib_detected_OR_form_components_present: true }
  extracts_from: _extracted-codebase.md (form lib if any) + sample form components
  mirror_existing: true
  fallback: ai-patterns/forms.md

- name: i18n
  kind: pattern
  triggers: { i18n_lib_detected: true }
  extracts_from: _extracted-codebase.md (i18n lib + key convention + locales)
  mirror_existing: true
  fallback: ai-patterns/i18n.md

- name: rendering-strategy
  kind: pattern
  triggers: { ssr_capable_framework_detected: true }
  extracts_from: _extracted-codebase.md (framework + render mode config)
  mirror_existing: true
  fallback: ai-patterns/rendering-strategy.md

- name: ssr-safety
  kind: pattern
  triggers: { ssr_enabled: true }
  extracts_from: _extracted-codebase.md + sample components using window/document
  mirror_existing: true
  fallback: ai-patterns/ssr-safety.md

- name: data-fetching
  kind: pattern
  triggers: { query_lib_detected_OR_client_data_fetching_present: true }
  extracts_from: _extracted-codebase.md (query lib, TanStack Query / SWR / RTK Query / Apollo, or the hand-rolled fetch layer + cache convention)
  mirror_existing: true
  fallback: ai-patterns/data-fetching.md

- name: list-virtualization
  kind: pattern
  triggers: { large_list_or_table_rendering_detected: true }
  extracts_from: _extracted-codebase.md (virtualizer lib if any + list/table components > ~100 rows)
  mirror_existing: true
  fallback: ai-patterns/list-virtualization.md

- name: error-boundaries
  kind: pattern
  triggers: { component_framework_detected: true }
  extracts_from: _extracted-codebase.md (boundary primitive + error sink, Sentry etc.)
  mirror_existing: true
  fallback: ai-patterns/error-boundaries.md

- name: code-splitting
  kind: pattern
  triggers: { bundler_detected: true }
  extracts_from: _extracted-codebase.md (bundler + router + heavy deps)
  mirror_existing: true
  fallback: ai-patterns/code-splitting.md

- name: realtime-client
  kind: pattern
  triggers: { websocket_or_sse_or_realtime_lib_detected: true }
  extracts_from: _extracted-codebase.md (realtime transport/lib + auth + cache reconcile points)
  mirror_existing: true
  fallback: ai-patterns/realtime-client.md

- name: auth-session-client
  kind: pattern
  triggers: { auth_or_login_detected: true }
  extracts_from: _extracted-codebase.md (auth lib/SDK + token storage + HTTP client interceptor + router guards) + _extracted-idioms.md (session composable/service if any)
  mirror_existing: true
  fallback: ai-patterns/auth-session-client.md

- name: frontend-principles
  kind: rule
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Conventions (frontend section) + _extracted-idioms.md (composables/hooks)
  mirror_existing: true
  fallback: rules/frontend-principles.md

- name: i18n-rules
  kind: rule
  triggers: { i18n_lib_detected: true }
  extracts_from: _extracted-codebase.md § i18n (lib + locale set + translation field type + available-languages source + default/fallback locale) + _extracted-idioms.md (t()/$t() call convention, empty-translations factory, per-module locale layout)
  mirror_existing: true
  fallback: rules/i18n.md

- name: migration-frontend
  kind: rule
  triggers:
    migration_layout_detected: true   # only ships when migration pack is loaded (mirrors backend/migration-backend)
  extracts_from: _extracted-codebase.md § Stack + § Layering + _extracted-idioms.md (full)
  mirror_existing: true
  fallback: rules/migration-frontend.md

- name: add-page
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (router + page convention)
  fallback: commands/add-page.md

- name: add-component
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (component dir + naming)
  fallback: commands/add-component.md

- name: add-crud-page
  kind: command
  triggers: { primary_frontend_framework_detected: true, AND: { api_client_detected: true } }
  extracts_from: _extracted-codebase.md (page + form + table conventions)
  fallback: commands/add-crud-page.md

- name: add-feature
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Modules (sibling pages + module shape) + _extracted-idioms.md (wrappers/composables)
  fallback: commands/add-feature.md

- name: frontend-audit
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md § Stack (framework, router, data library AND VERSIONS from the lockfile, nine precedents/ui.md verdicts change with the version) + the route table + rendering mode per route + design-system wrappers + locales and themes + the Playwright harness
  fallback: commands/frontend-audit.md

- name: frontend-fix
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  fallback: commands/frontend-fix.md

- name: a11y-audit
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  fallback: commands/a11y-audit.md

- name: i18n-audit
  kind: command
  triggers: { i18n_lib_detected: true }
  fallback: commands/i18n-audit.md

- name: setup-storybook
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (component dir + root providers + i18n/theme mechanism + test runner)
  fallback: commands/setup-storybook.md

- name: refactor
  kind: command
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (component/state conventions) + STACK.md
  fallback: commands/refactor.md

- name: visual-check
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/visual-check/SKILL.md

- name: ssr-audit
  kind: skill
  triggers: { ssr_enabled: true }
  fallback: skills/ssr-audit/SKILL.md

- name: render-correctness-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/render-correctness-scan/SKILL.md

- name: critical-path-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/critical-path-scan/SKILL.md

- name: client-data-scan
  kind: skill
  triggers: { query_lib_detected_OR_client_data_fetching_present: true }
  extracts_from: _extracted-idioms.md (the project's API client name for the NET grep, its query-key factory and invalidation helper)
  fallback: skills/client-data-scan/SKILL.md

- name: routing-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (router + route table location) + _extracted-idioms.md (the project's table / card components that navigate)
  fallback: skills/routing-scan/SKILL.md

- name: i18n-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }   # the skill's locale-count gate prints N/A on a single-locale app
  extracts_from: _extracted-codebase.md (i18n lib + locale files + catalog layout) + _extracted-idioms.md (the project's code/LTR wrapper components for the 1a skip list)
  fallback: skills/i18n-scan/SKILL.md

- name: streaming-ssr
  kind: skill
  triggers: { ssr_enabled: true }
  fallback: skills/streaming-ssr/SKILL.md

- name: navigation-speed
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/navigation-speed/SKILL.md

- name: lcp-audit
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/lcp-audit/SKILL.md

- name: seo-audit
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (framework metadata primitive + router + i18n locales + sitemap/robots setup) + _extracted-idioms.md (the project's own SEO wrapper, useSEO() / <Seo>, for the META pattern)
  fallback: skills/seo-audit/SKILL.md

- name: image-optimization
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (image primitive in use, next/image / NuxtImg / NgOptimizedImage / astro:assets / <picture> / image CDN)
  fallback: skills/image-optimization/SKILL.md

- name: font-optimization
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (font mechanism, next/font / @nuxt/fonts / Fontsource / @font-face / remote Google Fonts; i18n locales for subset safety)
  fallback: skills/font-optimization/SKILL.md

- name: lighthouse-ci
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  fallback: skills/lighthouse-ci/SKILL.md

- name: bundle-analyze
  kind: skill
  triggers: { build_tool_detected: true }
  fallback: skills/bundle-analyze/SKILL.md

- name: a11y-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md (the project's own modal / dropdown / drawer wrapper names, for the interactive-surface trigger enumeration)
  fallback: skills/a11y-scan/SKILL.md

- name: a11y-code-scan
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-idioms.md (the project's button / icon-button / field wrapper names, for the BTN grep and the jsx-a11y components map)
  fallback: skills/a11y-code-scan/SKILL.md

- name: dev-server-start
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (workspace layout + app members + package manager + dev script + configured port)
  fallback: skills/dev-server-start/SKILL.md

- name: verify-with-playwright
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (routes to drive + auth gate + role set for the unauthorised lane + i18n locale mechanism) + .mcp.json (playwright MCP entry)
  fallback: skills/verify-with-playwright/SKILL.md

- name: component-playground
  kind: skill
  triggers: { primary_frontend_framework_detected: true }
  extracts_from: _extracted-codebase.md (component dir + shared input primitives + dev-route convention + existing component explorer, if any)
  fallback: skills/component-playground/SKILL.md
```
