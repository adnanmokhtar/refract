---
description: "Refactors, splits, renames or cleans up mobile code without changing what it does: routes, deep links, lifecycle order, permissions and app size stay as they are."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

## Pack overlay — mobile

Follow [`commands/refactor.md`](../../../../commands/refactor.md) with the verbs of [`refactoring-sweep`](../../code-quality/skills/refactoring-sweep/SKILL.md). Four things stay the same unless the user approved a breaking change:

- **Navigation:** routes, deep links, intent filters, push targets. Installed apps and sent links still use the old ones.
- **Lifecycle:** the order of start, stop and restore against the siblings; the keys saved state is stored under.
- **Size:** a net growth of the bundle is explained.
- **Platform APIs:** permissions, push and storage as the siblings use them.

New screen: `/add-screen`, `/add-feature`. Release and signing: the devops pack.

### Under `/task`

**Dispatched by `/task`** (`card=`, `record=`): the card's run record goes into `record=` as the run goes ([`card-run-record.md`](../../../snippets/card-run-record.md)) — `run.json` with the tier and the `dispatch`, `design.md` read by `plan-critic` before the first edit above trivial, and `review.md` from the one review rule's reviewers (§ 5 there), each stamped by `persist-review.sh` — exactly as the canonical [`commands/refactor.md`](../../../../commands/refactor.md) says. A copy without it builds and writes no record, and `/task` stops the card as a stale install.
