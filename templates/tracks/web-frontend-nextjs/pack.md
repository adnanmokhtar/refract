---
track: web-frontend-nextjs
emits:
  - path: ai/conventions/web-frontend-nextjs.md
    from: conventions.md
    merge: managed-block
  - path: .claude/rules/web-frontend-nextjs.md
    from: rules-template.md
    merge: managed-block
emits-conditional:
  - when: detected.app-router
    path: ai/patterns/nextjs-server-components.md
    from: patterns/server-components.md
    merge: managed-block
  - when: detected.pages-router
    path: ai/patterns/nextjs-pages-router.md
    from: patterns/pages-router.md
    merge: managed-block
  - when: dep.has(tailwindcss)
    path: ai/patterns/nextjs-tailwind.md
    from: patterns/tailwind.md
    merge: managed-block
references-existing-pack: templates/packs/frontend/references/nextjs.md
---

# Pack contract: web-frontend-nextjs

The front matter is the contract; its modes and clauses are explained in `templates/tracks/_loader.md`. The long reference stays in
`templates/packs/frontend/references/nextjs.md`. The conditional sources do not exist yet: `apply-pack.sh` records each as a gap.
