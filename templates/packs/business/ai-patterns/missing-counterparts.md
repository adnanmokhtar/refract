---
name: missing-counterparts
description: Pattern — every Create needs Delete; every Send needs Resend; every Enable needs Disable. The forward+inverse rule for business cycles.
kind: ai-pattern
pack: business
---

# Pattern: Missing counterparts

> **Hard rule:** every action a person can take ships with its way back (or its completion or recovery), in at most 3 clicks, done by the system and not by a support ticket, with an audit row and a notice to the others it affects.

**Use it** when a feature is checked before launch, before a store or privacy review (App Store Guideline 5.1.1(v): an app that creates accounts must delete them in the app; GDPR erasure), and while planning.
**Not for** read-only features, a legal hold (write the exception down, add no fake delete), or an act that cannot be undone and says so (a signed contract, a finished transfer).

**Cite, each as `path:line`:** the action's handler, the undo's handler, the screen that offers the undo, its audit row, its notice to the people affected. One missing is a finding, not a note. Never claim "every action has an undo" without `check-business-coverage`'s coverage block or `@business-auditor`'s cycle register.

> **Project-specific block** — filled only by an extraction run (`/setup-project` Phase 4.6, from `.claude/_extracted-codebase.md § Business cycles`). Until then read the live list from `check-business-coverage` (`pairs.txt`).
>
> - **Cycles audited so far**: `<list>`
> - **Half-cycles flagged**: `<list>`
> - **Resolution path**: `<usually a small screen addition>`

## What half-cycles actually cost

| Shipped without its other half | What it cost |
|---|---|
| Subscribe, no unsubscribe | Refused as a dark pattern; pulled from app stores |
| Order placed, no confirmation mail | The dashboard looked healthy while support calls rose |
| Approval queue, no "decided" notice | Admins forgot the queue; people waited hours for a made decision |
| Reset link that expired at once | People locked out; each became a support case |
| Export stuck on "running" | People retried and filled the queue with copies |
| Empty search, blank screen | Read as "broken"; people left without reporting it |

In all six the action worked and the metric looked fine; the cost landed where nobody measured. That is why a half-cycle is a defect on the day it ships, not a backlog item.

## The pairs

| Action → undo | |
|---|---|
| **Account** | sign up → delete account · grant → revoke permission · add → remove member · invite → revoke · block → unblock · lock → unlock device |
| **Money** | subscribe → cancel · start trial → end early · pay → refund or ask for one |
| **Links** | connect → disconnect · share → revoke share · follow → unfollow |
| **Content** | save → discard draft · submit → edit or cancel before it commits · hide → restore · pin → unpin · bookmark → remove · sign → revoke signature · encrypt → decrypt |
| **Settings, time** | enable → disable · notify → mute · set → cancel reminder · schedule → cancel |

| Action → completion | Action → recovery when it fails |
|---|---|
| send mail → delivered or bounced | card payment → another card, contact the bank |
| submit form → confirmation page and mail | form → retry with the values kept |
| start a job → status the person sees | upload → resume where it stopped |
| long export → notice and download link | code entry → resend, or call |
| ask for approval → the decision reaches them | sync → retry, keep locally, say so · search → loosen filters, "no results" with a hint |

## Project-specific anchors

Filled only by an extraction run, from `business-flows.md`. Example shape:

```
| Forward | Inverse | Status | Path |
|---|---|---|---|
| signup.completed | account.deleted | ✓ | Settings → Delete account → confirm |
| subscription.started | subscription.cancelled | ✗ MISSING | none yet |
```

## Anti-patterns

- The undo is behind five menus, only in the API, or a support ticket: for most people it is not there.
- It says "cancelled" and the row stays active.
- It leaves no audit row ("who removed my access?") or tells nobody (a member removed without knowing).

## See also

`check-business-coverage` finds these (§1–§6) and `@business-auditor` judges and walks them. `@workflow-integrity` asks whether the way back is a legal, guarded move; `@domain-model-auditor` whether the record's limits hold. `/suggest-metrics --funnel=<flow>` measures one flow. The principle: `business-completeness.md`.
