---
name: component-playground
description: "Shows one shared component alone on a development-only page with a control for each real prop, in a repo with no Storybook, Histoire, Ladle or *.stories file. Where one exists, write a story there instead."
kind: skill
pack: frontend
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: component-playground

1. **Is there already an explorer?** `ls -d .storybook .ladle histoire.config.*` and `rg --files -g '*.stories.*' -g '*.story.{vue,svelte}' -g '!**/node_modules/**' .` Anything found: stop, name it, and write a story there (`/setup-storybook` fills gaps).
2. **Props and events come from the component's source,** with the lines cited. Cannot be read: stop; never invent one.
3. **Build the page** in the project's own framework, router and shared inputs, one control per prop. A `string` that is really a fixed list: read how it is used. List each event as it fires.
4. **Place it** in the existing `_dev/` or `_playground/` folder, else `<routes-root>/_playground/`, at `/_playground/<component>`. Load it only inside the framework's own development check (`import.meta.env.DEV`, `process.env.NODE_ENV !== 'production'`), so it never ships. Only the router imports it.
5. **Render it** with `visual-check`, use the main control once by keyboard and check its name. No picture path, no PASS.

## Output

```
component-playground — <Component>
Prior art: none found   Source: <path:lines> (<n> props, <n> events)
Controls: <prop (control)>…   Route: /_playground/<name> (dev only: <check>)
Render: visual-check <result>  <picture path>
```

Delete it when the component's props settle.
