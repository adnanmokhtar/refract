---
name: component-playground
description: "Use when asked to test one shared component alone, play with its props or see it with odd values, in a repo with no Storybook, Histoire, Ladle or *.stories file: a development-only page with a control for each real prop. With one, write a story there instead."
kind: skill
pack: frontend
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: component-playground

One component, on a page only developers can open, with a control for each prop.

## Run

1. **Is there already an explorer?** `ls -d .storybook .ladle histoire.config.*` and `rg --files -g '*.stories.*' -g '*.story.{vue,svelte}' -g '!**/node_modules/**' .` Anything found: stop, name it, and write a story there (`/setup-storybook` fills gaps).
2. **Read the component's props and events from its source** and cite the lines: `defineProps` and `defineEmits` (Vue), the props type (React), `$props()` or `export let` (Svelte), `input()` and `output()` or their decorators (Angular). Cannot be read: stop; never invent one.
3. **Build the page** in the project's own framework, router and shared inputs: true or false → switch, text → input, number → number input, a fixed list → select, object or list → JSON text. A `string` that is really a fixed list: read how it is used. List each event as it fires.
4. **Place it** in the existing `_dev/` or `_playground/` folder, else `<routes-root>/_playground/`, at `/_playground/<component>`. Load it only inside the framework's own development check (`import.meta.env.DEV`, `process.env.NODE_ENV !== 'production'`), so it never ships. Only the router
   imports it.
5. **Render it** with `visual-check`, use the main control once by keyboard and check its name. No picture path, no PASS.

## Output

```
component-playground — <Component>
Prior art: none found   Source: <path:lines> (<n> props, <n> events)
Controls: <prop (control)>…   Route: /_playground/<name> (dev only: <check>)
Render: visual-check <result>  <picture path>
```

Delete it when the component's props settle.

Neighbours: `verify-with-playwright` (a component on a real page), `/add-component`, `@design-system-guardian` (ui-ux).
