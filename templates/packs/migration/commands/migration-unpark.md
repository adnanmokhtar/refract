---
description: "Bring a parked migration feature back with the status and phase it had, once its blocker is gone."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /migration-unpark <feature-id> --reason="<what changed>"

**Halt and write nothing unless** the row is `parked`, `prior_status` (`unverified`, `in-progress`, `halted`, `failed`) and `prior_phase` are filled, `ai/migration/parked/<id>.md` exists, and the reason is given. Read that file: is what it asked for done?

Write together, or not at all:

1. The row: `status: <prior_status>`, `phase: <prior_phase>`, `unparked_at`, `unparked_reason`; remove the `parked_*` and `prior_*` fields.
2. Move `ai/migration/parked/<id>.md` to `ai/migration/parked/_resolved/<id>.md`; never delete it.
3. `_history.md`: `<ts> | unpark | <id> | resolution: <text>`.

Output: id, status and phase restored, days parked. After three or more, propose `/migration-replan`.
