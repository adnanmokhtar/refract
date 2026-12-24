---
description: Backend lane preset of the delivery /add-feature — hands it the ask with --lane=backend. Installed as /add-feature.backend beside it.
allowed-tools: [Read, Grep, Glob, Skill]
---

# /add-feature.backend <description | specs/<file> | Spec-ID> [flags]

Use it when the ask is an endpoint, job, service, table or module and you want the lane chosen. Call this through the Skill tool and do nothing else:

```text
/add-feature --lane=backend <the ask, verbatim, with every flag the user passed>
```

## Where the procedure that lived here went

Into the lane skill, `.claude/skills/lane-backend/SKILL.md` (delivery pack), under the same section names.

A card `/task` sent on the full path comes through with every field; the command keeps its run record
([`card-run-record.md`](../../../snippets/card-run-record.md)).

## When it is missing

No `/add-feature` with `pack: delivery`, or no lane skill: an older install. Never build from memory. Stop and print
`Missing: the delivery pack — run /setup-project --refresh (it installs delivery always-on).`
