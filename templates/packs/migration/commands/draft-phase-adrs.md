---
description: "After /migration-phase <N> --audit-only: put every place V2 departs from V1 to the user once, and draft an ADR only for those they choose to keep, so the ports can then run unattended."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /draft-phase-adrs <N> [--exclude-features=<ids>] [--include-cross-cutting]

The normal answer to "V2 differs from V1" is to change V2, with no ADR. An ADR records a break the user chose, in their own words (`user_decision_quote:`). Batching changes when they decide, not whether.

Needs `ai/migration/audits/phase-<N>.md` and the audits of phase N. Writes only in `ai/decisions/`; rows, contracts and code change later, in the ports.

1. **Collect** from the phase summary and each audit (its decision and halts) every departure from V1. Check each cited `path:line` still says it.
2. **Sort.** A pure repair of parity needs no decision: leave it to the port. One waiting on another repo is a question for that repo, not an ADR. The same departure in two or more features is one item (`--include-cross-cutting`, on by default). Parked and deprecated rows are left out.
3. **Ask, item by item:** (a) as V1, the default; (b) keep V2, with an ADR; (c) drop the V1 feature, with an ADR. **No answer means no ADR**: it stays a gap for the port. Never choose (b) or (c) for the user.
4. **Draft** one ADR per (b) or (c), next free number, `ai/decisions/NNN-<slug>.md`, always `proposed`, the shared ones first.
5. **Write the index** `ai/decisions/_phase-<N>-decisions.md`; `/migration-phase --chain` and `--unattended` read it. One line in `ai/dynamic/changelog.md`.

```markdown
# ADR-NNN: <decision>
> **Status**: proposed
> **Date**: <UTC> · **Phase**: <N> · **Features covered**: <ids> · **Supersedes**: <ADR | none>
> **Audit refs**: <paths>

user_decision_quote: "<the user's own words>"

## Context            <V1 and V2, each with path:line; why a decision is needed>
## Decision           <what we will do, one meaning only>
## Rationale          <why, and what it costs>
## Alternatives considered   <"as V1" is always one of them>
## Implications for the port
Contract § Known V1 bugs · parity tests (what changes) · V2 files · translations · permissions script before cutover · end date
## Open questions
## Sign-off
- [ ] User read and approved on <date>
- [ ] Linked from each ledger row (`intentional_break: ADR-NNN`)
- [ ] Cited in each contract
```

```markdown
# Phase <N> decisions index
> **Status**: drafts pending review
## ADRs drafted
| ADR | Title | Type | Features | Status |
|---|---|---|---|---|
## Backend / cross-repo coordination items (not ADRs)
| Item | Affected features | Recipient | Notes |
|---|---|---|---|
## Decisions deferred
<features with no ADR, and why>
```

Check: every P0 of the phase has an answer, an ADR or a line for another repo; every ADR is in the index and says `proposed`.

Output: each ADR with its link and one line on what it decides. Next: the user reads them and sets `Status: accepted`, then `/migration-phase <N> --chain`. The same decision in two phases in a row is worth a project rule.
