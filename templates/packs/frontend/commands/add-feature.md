---
description: Frontend lane preset of the delivery /add-feature — hands it the ask with --lane=frontend. Installed as /add-feature.frontend beside it.
allowed-tools: [Read, Grep, Glob, Skill]
---

# /add-feature.frontend <description | specs/<file> | Spec-ID> [flags]

Use it when the ask is a page, component, form or client state and you want the lane chosen. Call this through the Skill tool and do nothing else:

```text
/add-feature --lane=frontend <the ask, verbatim, with every flag the user passed>
```

## Where the procedure that lived here went

Into the lane skill, `.claude/skills/lane-frontend/SKILL.md` (delivery pack), under the same section names.

## When it is missing

No `/add-feature` with `pack: delivery`, or no lane skill: an older install. Never build from memory. Stop and print
`Missing: the delivery pack — run /setup-project --refresh (it installs delivery always-on).`
