---
description: "Set one migration feature aside with a reason so it does not block its phase gate; /migration-unpark brings it back. For real blockers, not for hard work or a flaky test."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /migration-park <feature-id> --reason="<text>" [--blocker=<type>]

For a decision nobody has made, work by a third party, an architecture question of its own, or a break whose ADR is not ready. `--blocker`: `decision-pending`, `third-party`, `arch-debt`, `adr-needed`, `other`. A feature that will never be ported: `/migration-deprecate`.

**Halt and write nothing unless** the row exists, its status is `unverified`, `in-progress`, `halted` or `failed`, and the reason is at least one sentence.

Write together, or not at all:

1. The ledger row; `prior_status` and `prior_phase` are what `/migration-unpark` restores:

   ```yaml
   status: parked
   parked_reason: |
     <text>
   parked_blocker: decision-pending
   parked_at: <UTC>
   parked_by: <user>
   prior_status: unverified
   prior_phase: 4
   ```
2. `ai/migration/parked/<id>.md`: frontmatter `feature_id`, `parked_at`, `blocker`; then the reason, what must happen to unpark, both paths, phase, link to the audit, when to look again.
3. `_history.md`: `<ts> | park | <id> | blocker: <type> | reason: <one line>`.

The phase gate then passes over the row. `/migration-status` keeps showing it (a warning after 90 days) and `/migration-final` does not complete while it is parked.

Output: id, name, blocker, old status and phase, files written, `/migration-unpark <id>`.
