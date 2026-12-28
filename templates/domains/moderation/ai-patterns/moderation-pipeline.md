---
name: moderation-pipeline
description: "Pattern: Moderation pipeline (scan, queue, audited action, appeal)"
kind: ai-pattern
---

# Pattern: Moderation pipeline (scan, queue, audited action, appeal)

Wherever one user's content is seen by another. Private drafts are scanned when they become visible; editorial work a person signs off still matches uploads against known hashes.

| Verdict | Who sees it | What follows |
|---|---|---|
| `clear` | everyone | nothing |
| `review` | the author only | a queue item with deadline; also the result of a scanner error |
| `block` | the author, with the reason | an action by `rule:<version>`, which can be appealed |
| `illegal` | nobody | the evidence path below |

- **Create and edit save as `author_only` first**, then queue one job that judges: hash match first and final, then the classifier. The verdict is cached by content hash (text, media, link targets) with policy, model and hash-list versions. **Errors are not stored as verdicts**, or one outage would hold that content for good.
- **Visibility moves only `WHERE content_hash =` the one judged**: an edit in between has queued its own job. Queue item, action and outbox row (feed, search, CDN purge) go in the same transaction.
- **Read paths filter on `visibility` in one shared place**: feed, search index, counts, notifications, direct link, API, export. One forgotten path is the usual hole.
- **`moderation_actions`** is append only: actor or rule, target, reason code, evidence, `reverses_action_id`. A reversal restores and is recorded.
- **`reports`** unique `(reporter, content)`, limited per reporter, weighed by past accuracy and account age. A high score opens a queue item, nothing more. The target's view is built from allowed fields: the report's wording or exact time alone can give the reporter away.
- **Moderators** work in their area under personal accounts; what they **look at** is logged too. Blur and mute by default. No permanent ban by score alone.
- When the hash list grows, old media is matched again.

## Evidence path

For a match, or a high-confidence child-abuse score without one. Block first, then store: the file, its hash, who uploaded it, when and from where, write-once, encrypted, readable by two or three named people. Lock the account and tell the user nothing that reveals the report. File it from a job that retries until the authority confirms, and keep its receipt number. Purge the CDN and derived pictures, not the evidence. Delete the evidence when the legal period ends. A near match on a perceptual hash can be wrong: decide with counsel who confirms before the report, and keep it blocked meanwhile. In the US, apparent child sexual abuse material goes to NCMEC and is preserved for a year. Such material never enters logs, chat, test data or an AI tool. Scanning private messages has its own limits, in the EU above all.

## Shadow ban

Applied when reading, on the server; the author's view shows plausible numbers through the same code and timing. If your law requires telling people about a restriction (the EU's Digital Services Act does, with few exceptions), do not use it.

Prove: scanner off, new posts stay with their author; approved, then edited to something forbidden, gone from feed, search and direct link; fifty reports from new accounts remove nothing.
