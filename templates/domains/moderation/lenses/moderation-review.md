# Moderation review lens: domain `moderation`

Read by `@security-auditor` on top of its own review. Find the one place that decides who sees content, and every read that should use it. **!** blocks the merge.

- **!** Can this content reach another user before a verdict: feed, search, notification, preview, media URL?
- **!** Is a new content type or write path missing from the scan? Does an edit go through it too?
- **!** What does a scanner error or timeout publish?
- **!** Is media judged by a classifier alone, with no known-hash match first?
- **!** Does anything delete matched illegal content, treat it as ordinary, or lose its report?
- **!** An action with no actor or rule version, reason and record? One that cannot be appealed, or whose author decides the appeal?
- **!** Can the target learn who reported: a field, free text, a time, an event, an export?
- **!** Does a count of reports remove anything by itself?
- Could a late verdict land on a newer version?
- Does a reversal restore everything? Does a ban end sessions and sockets?
- Does a moderator gain power outside their area?
- Can a shadowed user notice?
- Does flagged content reach logs, tickets or another provider?

"We removed it anyway" and "moderators are trusted" clear nothing. Private drafts need no scan until shown. Whether a law applies is not yours to decide: Unconfirmed, for counsel.
