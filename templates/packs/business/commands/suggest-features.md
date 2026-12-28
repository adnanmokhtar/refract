---
description: "Use when asked what to build next or what a product like this is missing. Compares the product with its goals, requests and domain, and writes ranked missing capabilities, each ready for /analyze-task."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /suggest-features [<scope>]

Write a file of missing capabilities a person can pick from and build, and name what should wait: more features is not the goal. No spec, no code. One feature's gaps: `/audit-business <feature>`. What to measure: `/suggest-metrics`. `<scope>` narrows it ("booking", "admin").

**A capability is written only if it passes all three:**
1. **Warranted by this business:** a goal in `ai/project-goals.md`, a rule or direction in `ai/business-rules.md`, something customers or staff keep asking, a persona's job. The domain checklist counts only beside one of those, or under its own heading `Common in this domain — no signal from this business yet`.
2. **Missing**, against what the code has, not what you assume.
3. **Ready for `/analyze-task`:** what it is, its value, what it touches, what already exists.

## 1. Read

- The domain, from `ai/business-domain.md` and `~/.claude/templates/business-domains/<domain>/` (unclear: ask once, never guess). Cite its `feature-checklist.md` by section, with its lists "Things v1s commonly miss" and "Things often over-built".
- `ai/users-and-personas.md` (missing: go on, and print `Not validated: personas, reach inferred`), `ai/project-goals.md`, `ai/roadmap.md`, `ai/business-rules.md`. A candidate against a recorded rule is named as such.
- What people keep asking: the board's last 60 days (`/task`'s provider, read-only) and the FEATURE REQUEST lines in `ai/_history.md`.
- **What exists, from the code,** one row each: `capability | surface | full / partial / stub`.

## 2. Compare, rank, write

Rank by value × reach × effort (`have-infra` or `greenfield`, naming what it builds on); anything this business asked for ranks above a checklist-only item. Each is `recommend-capability` (missing), `complete-capability` (partial; name the gap) or `defer-capability` (wait; say why). Several need one missing piece (a queue, a notice channel): put that first. Nothing worth adding: say `capability coverage complete for <domain>`; never fill a quota.

Write `ai/business/feature-recommendations.md`, dated, added below earlier runs, grouped by checklist section, the wait list last. A block missing any of its lines is fixed or dropped:

```
### [Follow-up] Reminder for an unfinished booking   recommend-capability · value: HIGH · reach: HIGH · effort: have-infra
What:     a message to a client who left before confirming, with a link back
Why:      <the money, retention or trust it serves>
Touches:  Booking (has status), Client (has contact), a scheduler, the mail channel
Have:     status and contact; missing the trigger, template and send
Warrant:  goal: … | asked: 4 cards (#…) | rule: … | checklist only (§ …)
→ Spec it:   /analyze-task "reminder for an unfinished booking, with a link back"
→ Then build: /add-feature specs/<generated-id>.md
```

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
