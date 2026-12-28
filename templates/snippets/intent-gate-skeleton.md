---
purpose: Universal intent-routing table shape — extend per command; do not copy universal rows into each file verbatim.
---

# Intent gate (skeleton)

Read the user's words **before** heavy work. A command links here and adds only its own rows.

| User intent keywords | Typical route | Action |
|---|---|---|
| "add" / "new" / "create" / "build" / "implement" (new capability) | `/add-feature` or pack-specific add command | Halt; route |
| "fix" + ("bug" / "broken" / "wrong" / "crash") | `/fix-bug` | Halt; route |
| "audit" / "review" / read-only | Audit or review command | Halt; route |
| "enhance" / "improve" / "polish" / "better look" (existing UI) | `/enhance-ui` or `/polish` | Proceed or route |

Ambiguous: **one consolidated question**, then route.
