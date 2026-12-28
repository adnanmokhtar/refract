---
purpose: Canonical closure-verb vocabulary for scanner artifacts (skills, ai-patterns, auditor agents). Every emitted finding carries exactly one. Link here instead of redefining them per file.
---

# Closure verbs — the vocabulary every finding closes with

**Exactly one verb per finding.**

| Verb | Emit it when | It carries |
|---|---|---|
| `report-with-fix` | The pattern matched **and** this artifact owns the fix. | `<file:line>`, the matched pattern, the replacement in the **project's own primitive**. |
| `report-flagged` | The finding is real, but the fix is a **decision this artifact cannot make alone**: an architectural change, a flag with blast radius, a tolerance or budget nobody set. | `<file:line>`, why it is not mechanical, **who decides** (an ADR, a named owner, a named command). Never used to avoid writing a fix. |
| `halt-handoff` | The finding belongs to a **different named owner**: a sibling skill, pattern or pack. | The owner **by name** and the evidence handed to it. |
| `dismiss` | The **carve-out applies**: the code is deliberately this way and correct. | The carve-out and why, **recorded so the next scan does not re-open it**. A carve-out in § False positives needs this verb. |
| `halt-missing-cite` | A drafted claim cannot be anchored to a `<file:line>` (or the artifact's equivalent). | Nothing: the finding does not ship. |

An artifact may add verbs for a mechanical move it owns (`split-route`, `move-to-effect`, `key-async-data`), as refinements of `report-with-fix`, listed in its own `## Closure verbs`. They never replace
the five: a consumer that does not know a private verb must still route the finding.
