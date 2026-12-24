# Webhook review lens: domain `webhook`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/webhook-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. Follow one event three times: forged, sent twice at once, and with a crash half way. Then ask of each changed route, handler and sender. **!** blocks the merge.

- ! Is anything read, stored or looked up on trust before the signature is checked?
- ! Is it checked over the bytes received, by this provider's scheme, in constant time? Does a short signature cause a 500?
- ! Is there a way round: a flag, an environment, an older route, an empty secret?
- ! Do two deliveries at once give one effect? Is there a unique key?
- ! If the work fails after the event is recorded, who does it later?
- ! Does the key drop something real: the same id with a new state, another account?
- ! Is the tenant taken from our record, not from the body?
- Can an old message be sent again?
- Is slow work done before the answer?
- What if this event comes before the one it depends on?
- Does one bad event stop the batch?
- Are failed events seen by someone, and can they be run again?
- Can the secret be changed without losing events?
- Are bodies with personal data logged, or kept for ever?
- Is a test event told from a live one?
- Sending: signed with time, same id on retry, private addresses refused, redirects not followed, an end to retries?

## Refute

Drop it when the provider's library, a shared guard or a unique key covers it: quote it, and show this route uses it. A gateway that checks signatures counts only if the service cannot be reached another way. Still open: Unconfirmed, with the `/simulate-webhook` case that settles it. Print every finding; note each question `found` or `looked, none`.
