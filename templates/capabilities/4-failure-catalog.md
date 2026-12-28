---
artifact: capability-4-failure-catalog
purpose: "ai/failures/: what tried-and-failed knowledge must hold, and who must read it."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 4. Failure catalog

`ai/failures/_index.md` is the whole catalog: one `###` entry per failed approach under `## Catalog`, in the format that file shows. Hooks and
`gen-memory-catalog` read those headings, so no table and no file per failure.

- **An entry cites its incident** (PR, commit, dated note) and says what would have to change before anyone tries again. Without evidence it
  is hearsay: leave it out.
- **NEVER delete one.** Conditions changed: change its status and name the ADR.
- Every agent that decides architecture reads the catalog first. A proposal that matches an ACTIVE entry shows it in the plan and needs the
  person's explicit yes; it outranks a pack rule that says "use X".
- `/learn-from-task` writes one when the person says that an approach must not be tried again.
