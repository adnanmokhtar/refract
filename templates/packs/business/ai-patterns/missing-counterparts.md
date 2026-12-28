---
name: missing-counterparts
description: "Pattern: every action a person can take ships with its way back, its end and its recovery. Which pairs are owed, and what shipping half of one has cost."
kind: ai-pattern
pack: business
---

# Pattern: Missing counterparts

> **Hard rule:** every action a person can take ships with its way back (or its completion or recovery), in at most 3 clicks, done by the system and not by a support ticket, with an audit row and a notice to the others it affects.

**Not for** read-only features, a legal hold (write the exception down, add no fake delete), or an act that cannot be undone and says so (a signed contract, a finished transfer).

**Cite, each as `path:line`:** the action's handler, the undo's handler, the screen that offers it, its audit row, its notice. One missing is a finding. "Every action has an undo" needs `check-business-coverage`'s coverage block or `@business-auditor`'s cycle register behind it.

> **Project-specific block** — filled only by an extraction run (`/setup-project` Phase 4.6, from `.claude/_extracted-codebase.md § Business cycles`). Until then read the live list from `check-business-coverage` (`pairs.txt`).
>
> - **Cycles audited so far**: `<list>`
> - **Half-cycles flagged**: `<list>`
> - **Resolution path**: `<usually a small screen addition>`

## What half-cycles actually cost

| Shipped without its other half | What it cost |
|---|---|
| Subscribe, no unsubscribe | Refused as a dark pattern; pulled from app stores |
| A purchase, no confirmation mail | The dashboard looked healthy while support calls rose |
| Approval queue, no "decided" notice | Admins forgot the queue; people waited hours for a made decision |
| Reset link that expired at once | People locked out; each became a support case |
| Export stuck on "running" | People retried and filled the queue with copies |
| Empty search, blank screen | Read as "broken"; people left without reporting it |

In all six the action worked and the metric looked fine; the cost landed where nobody measured.

## The pairs people forget

- **Undo:** block → unblock · start trial → end early · share → revoke · connect → disconnect · submit → edit or cancel before it commits · hide → restore · notify → mute · schedule → cancel · sign → revoke signature. An app that creates accounts must delete them in the app (App Store Guideline 5.1.1(v)).
- **Completion:** mail → delivered or bounced · job → a status the person sees · long export → notice and link · ask for approval → the decision reaches them.
- **Recovery:** payment → another method · form → retry with the values kept · upload → resume · code → resend, or call · sync → keep locally, say so.

It is not there for most people when it sits behind five menus or only in the API; when it says "cancelled" and the row stays active; or when it leaves no trace ("who removed my access?").

## Project-specific anchors

Filled only by an extraction run, from `business-flows.md`: `| Forward | Inverse | Status | Path |`.
