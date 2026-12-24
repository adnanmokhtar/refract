# Moderation review lens: domain `moderation`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/moderation-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. Then find the one place that decides who sees content, and every read that should use it. Put each question to every changed write, read, action and report path. **!** blocks the merge.

- ! Can this content reach another user before a verdict: feed, search, notification, preview, media URL?
- ! Is a new content type or write path missing from the scan? Does an edit go through it too?
- ! What does a scanner error or timeout publish?
- ! Is media judged by a classifier alone, with no known-hash match first?
- ! Does anything delete matched illegal content, treat it as ordinary, or lose its report?
- ! Is there an action with no actor or rule version, reason and record?
- ! Is there an action, automatic ones included, that cannot be appealed, or whose appeal its author can decide?
- ! Can the target learn who reported: a field, free text, a time, an event, an export?
- ! Does a count of reports remove anything by itself?
- Could a late verdict land on a newer version?
- Does a reversal restore everything the action took away? Does a ban end sessions and sockets?
- Does a moderator gain power outside their area?
- Can a shadowed user notice?
- Does flagged content reach logs, tickets or another provider?

## Refute

Drop it when you can quote the default that hides content, the shared query filter, or the allowed-fields serializer. "We removed it anyway", "moderators are trusted" and "it is only in the API response" clear nothing. Private drafts need no scan until shown. Whether a law applies is not yours to decide: Unconfirmed, for counsel. Print every finding; note each question `found` or `looked, none`.
