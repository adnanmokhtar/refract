---
name: moderation-pipeline
description: "Pattern: Moderation pipeline (scan, queue, audited action, appeal)"
kind: ai-pattern
---

# Pattern: Moderation pipeline (scan, queue, audited action, appeal)

**Use it** wherever one user's content is seen by another: posts, comments, pictures, profiles, reviews, names, messages.

**Not** for private drafts (scan when they become visible), internal tools with no user content, or editorial work a person already signs off (still match uploads against known hashes).

## Shape

| Verdict | Who sees it | What follows |
|---|---|---|
| `clear` | everyone | nothing |
| `review` | the author only | a queue item with deadline; also the result of a scanner error |
| `block` | the author, with the reason | an action by `rule:<version>`, which can be appealed |
| `illegal` | nobody | the evidence path below |

- `content`: `visibility`, `content_hash` of everything shown (text, media, link targets), `version`.
- `moderation_actions`: append only. Actor or rule, target, reason code, evidence, `reverses_action_id`.
- `reports`: unique `(reporter_id, content_id)`. A weighted score opens a queue item, nothing more. Weigh a reporter by past accuracy and account age.
- `appeals`: one open per action, decided by another person.

Read paths filter on `visibility` in one shared place (feed, search index, counts, notifications, direct link, API, export). One forgotten path is the usual hole.

## Example: one entry point for create and edit

Adapt to the project's own repository, queue and scanner.

```ts
// Create and edit both save with visibility 'author_only' first, then queue this job.
async function judge(contentId: string) {
  const c = await repo.get(contentId);
  const key = [c.contentHash, policy.version, model.version, hashList.version].join(':');

  let v: Verdict;
  try {
    v = await verdicts.getOrCompute(key, async () => {
      const match = c.media.length ? await hashes.match(c.media) : null; // first, and final
      if (match) return { kind: 'illegal', match };
      return policy.decide(await classifier.score(c));                   // clear | review | block
    });
  } catch (e) {
    metrics.increment('scan.error');
    v = { kind: 'review', why: 'scanner_error' };                        // hold, never publish
  }

  if (v.kind === 'illegal') return evidencePath.handle(c, v.match);

  await db.tx(async (tx) => {
    // Only the version that was judged. An edit in between has queued its own job.
    const n = await tx.content.setVisibility(c.id, visibilityFor(v), { ifHash: c.contentHash });
    if (n === 0) return;
    if (v.kind === 'review') await tx.queue.open(c.id, v);
    if (v.kind === 'block')
      await tx.actions.insert({ rule: `auto:${policy.version}`, target: c.authorId,
        contentId: c.id, action: 'remove', reason: v.reason });          // appealable like any other
    await tx.outbox.add('content.visibility_changed', { id: c.id });     // feed, search, CDN purge
  });
}
```

Errors are not stored as verdicts, or one outage would hold that content for good.

## Evidence path

Block first, then store: the file, its hash, who uploaded it, when and from where, write-once, encrypted, readable by two or three named people. Lock the account. File the report from a job that retries until the authority confirms, and keep its receipt number. Purge the CDN and derived pictures, not the evidence. Delete the evidence when the legal period ends. A near match on a perceptual hash can be wrong: decide with counsel who confirms before the report, and keep the content blocked meanwhile.

## Shadow ban

Applied when reading, on the server. The author's own view shows plausible normal numbers, through the same code and timing. If your law requires telling people about a restriction (the EU's Digital Services Act does, with few exceptions), do not use it.

## Prove it

- Scanner switched off: new posts stay with their author.
- Approved, then edited to something forbidden: gone from feed, search and direct link.
- Edited while the first scan ran: the first verdict changes nothing.
- A test hash in the list: evidence stored, report queued, no delete call.
- Fifty reports from new accounts: a queue item, nothing removed.
- The target's API answer: no trace of the reporter.
