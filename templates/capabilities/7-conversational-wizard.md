---
artifact: capability-7-conversational-wizard
purpose: "--wizard: the steps, and what may never happen in it."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 7. Wizard

Runs with `--wizard`. Offer it, never start it, when CREATE has a prompt under 50 characters and no README, or when detection left three or
more `[CONFLICT]` or `[UNKNOWN]`.

One question a step, each with what was inferred and from where, so that Enter accepts it:

1. Mode. 2. Tracks. 3. Business domain. 4. Mission in one line. 5. Target users. 6. Business model. 7. Maturity.
8. Success figures, 9. constraints, 10. what it will not be: always asked, never inferred. 11. Tools. 12. The plan, then yes or no.

- **The wizard NEVER applies by itself**: the person says yes at step 12.
- Step 12 shows the first lines of the real `CLAUDE.md`, one agent and `ai/conventions.md`, plus the files to write, leave and back up. A
  preview with a placeholder in it is a fault.
- A skipped question is written `_UNKNOWN_`, never filled in.
- On a later run the defaults come from what the setup wrote before (`ai/`, `.claude/codebase-profile.md`).
