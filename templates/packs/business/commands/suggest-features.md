---
description: "Use when asked what to build next or what a product like this is missing. Compares the product with its goals, requests and domain, and writes ranked missing capabilities, each ready for /analyze-task."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /suggest-features [<scope>]

Compare the whole product with what this business needs, and write a file of missing capabilities a person can pick from and build: `/suggest-features` → pick one → `/analyze-task "<it>"` → `/add-feature specs/<id>.md`. It writes no spec and no code. One feature's gaps: `/audit-business <feature>`. What to measure: `/suggest-metrics`. `<scope>` narrows it ("checkout", "admin").

**A capability is written only if it passes all three:**
1. **Warranted by this business:** a goal in `ai/project-goals.md`, a rule or direction in `ai/business-rules.md`, something customers or staff keep asking, a persona's job. The domain checklist counts only beside one of those, or under its own heading `Common in this domain — no signal from this business yet`.
2. **Missing**, against what the code has, not what you assume.
3. **Ready for `/analyze-task`:** what it is, its value, the entities and flows it touches, what already exists.

**And the reverse:** name what should wait. More features is not the goal.

## 1. Read

- The domain, from `ai/business-domain.md`, the entities and `~/.claude/templates/business-domains/<domain>/`. Unclear: ask once, never guess.
- `ai/users-and-personas.md` (missing: go on, and print `Not validated: personas, reach inferred`), `ai/project-goals.md`, `ai/roadmap.md`, `ai/business-rules.md`. A candidate against a recorded rule is named as such.
- What people keep asking: the board's last 60 days (`/task`'s provider, read-only) and the FEATURE REQUEST lines in `ai/_history.md`.
- **What exists, from the code:** routes, modules, entities, admin screens, integrations. One row each: `capability | surface | full / partial / stub`.
- That folder's `feature-checklist.md`, with its lists "Things v1s commonly miss" and "Things often over-built". Cite the section.

## 2. Compare, rank, write

Mark each `have`, `partial`, `MISSING` or `over-build`. Rank by value × reach × effort (`have-infra` or `greenfield`, naming what it builds on), but anything this business asked for ranks above a checklist-only item. Each is one of: `recommend-capability` (missing), `complete-capability` (partial; name the gap), `defer-capability` (wait; say why).

Write `ai/business/feature-recommendations.md`, dated, added below earlier runs, grouped by checklist section, the wait list last:

```
### [Marketing] Abandoned-cart recovery        recommend-capability · value: HIGH · reach: HIGH · effort: have-infra
What:     a message to a customer who left items in the cart, with a link back
Why:      <the money, retention or trust it serves>
Touches:  Cart (has status), Customer (has contact), a scheduler, the mail channel
Have:     cart and status; missing the trigger, template and send
Warrant:  goal: … | asked: 4 cards (#…) | rule: … | checklist only (§ …)
→ Spec it:   /analyze-task "abandoned-cart recovery: message a customer who left items, with a recovery link"
→ Then build: /add-feature specs/<generated-id>.md
```

## 3. Check

- Every block has What, Why, Touches, Have, Warrant and a `→ Spec it` line ready to paste; else fix or drop it.
- Nothing that exists is recommended; a partial is completed, not built again.
- The wait list is there when the checklist flags any. The person may still pick from it; the reason stays written.
- Nothing worth adding: say `capability coverage complete for <domain>`. Never fill a quota.
- Several need one missing piece (a queue, a notice channel): put that first.

One line in `ai/dynamic/changelog.md`: `Feature-gap analysis: <M> missing, <P> partial, <D> deferred`.

```
/suggest-features: <domain> · <scope>
Coverage: <have>/<total> · <M> missing · <P> partial · <D> deferred
Written: ai/business/feature-recommendations.md
Top: 1. [<section>] <name>  <value> <effort>  → /analyze-task "…"
Deferred: <items, why>
Not validated: <domain | personas inferred | none>
```

The file and the chat both end with `## What to do next`: each pick, best first, with its `/analyze-task` line.
