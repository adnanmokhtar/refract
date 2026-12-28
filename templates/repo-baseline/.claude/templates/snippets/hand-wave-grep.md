---
purpose: Canonical mechanical halt — grep draft output for vague tokens; cite or delete. Used by audit-style commands.
---

# Mechanical halt — hand-wave grep

**Before emitting findings or a final report:**

1. Grep the draft for `potentially`, `might`, `may`, `consider`, `could be`, `seems`, `appears to`, `possibly`, `unclear`, `unsure`, `TBD`, `etc.`, `and so on`, and what the command adds.
2. Anchor each hit on its own line (`<path:line>`, `<table.column>`, schema proof) or delete the line.
3. Grep again. One that survives without an anchor → **HALT**. So does `findings_emitted != findings_with_anchors`, where the command counts them.

Still there after one rewrite: under the project's `askPolicy` `technical: ask`, halt and ask whether to drop the lines or gather more evidence; under `technical: decide`, drop them and list each one in the
end report.
