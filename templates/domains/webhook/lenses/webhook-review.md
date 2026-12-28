# Webhook review lens: domain `webhook`

Read by `@security-auditor` on top of its own review; `/simulate-webhook` uses it too. Follow one event three times: forged, sent twice at once, and with a crash half way. **!** blocks the merge.

- **!** Is anything read, stored or looked up on trust before the signature is checked?
- **!** Checked over the bytes received, by this provider's scheme, in constant time? Does a short signature cause a 500?
- **!** Is there a way round: a flag, an environment, an older route, an empty secret?
- **!** Do two deliveries at once give one effect? By which unique key?
- **!** If the work fails after the event is recorded, who does it later?
- **!** Does the key drop something real: the same id with a new state, another account?
- **!** Is the tenant taken from our record, not from the body?
- Can an old message be sent again?
- Slow work before the answer?
- What if this event comes before the one it depends on?
- Does one bad event stop the batch?
- Are failed events seen by someone, and can they be run again?
- Can the secret be changed without losing events?
- Are bodies with personal data logged, or kept for ever?
- Is a test event told from a live one?
- Sending: signed with time, same id on retry, private addresses refused, redirects not followed, an end to retries?

A gateway that checks signatures counts only if the service cannot be reached another way.
