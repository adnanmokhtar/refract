---
description: Mobile-targeted refactor — preserves navigation contracts, platform lifecycle, and bundle budgets. Behaviour-preserving only; uses refactoring-sweep verbs.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

## Pack overlay — mobile

**Canonical orchestration:** [`commands/refactor.md`](../../../../commands/refactor.md).

### Mobile-specific gates

- **Navigation** — routes / deep links / intent filters unchanged unless explicitly approved as breaking.
- **Lifecycle** — no refactors that break Activity/Fragment/SwiftUI/React-Native lifecycle ordering vs siblings.
- **Bundle size** — net bundle growth must be justified (extract-method extracting shared code may shrink duplicate strings — cite in findings).
- **Platform APIs** — mirror sibling usage for permissions, push, storage.

### Dispatch

Follow [`commands/refactor.md`](../../../../commands/refactor.md); [`.claude/skills/refactoring-sweep/SKILL.md`](../../code-quality/skills/refactoring-sweep/SKILL.md); this pack's `STACK.md` + idioms.

### When NOT

New screen flow → `/add-screen` / `/add-feature`. Release/signing changes → DevOps pack commands.

### Under `/task`

**Dispatched by `/task`** (`card=`, `record=`): the card's run record goes into `record=` as the run goes ([`card-run-record.md`](../../../snippets/card-run-record.md)) — `run.json` with the tier and the `dispatch`, `design.md` read by `plan-critic` before the first edit above trivial, and `review.md` from the one review rule's reviewers (§ 5 there), each stamped by `persist-review.sh` — exactly as the canonical [`commands/refactor.md`](../../../../commands/refactor.md) says. This overlay adds a gate to the refactor, never a way around the record: a copy without it builds and writes no record, and `/task` stops the card as a stale install.
