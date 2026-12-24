---
description: "Use when asked to audit, review or check content moderation, user reports, bans or trust and safety, for example before opening posts, comments, uploads or chat to the public. Finds content served unscanned, illegal content deleted without a report, bans with no reason or appeal, and exposed reporters. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-moderation [<content type or path>]

Finds how harmful content could reach people, and how the moderation system itself could harm them. Reads code only: takes no action, runs no scanner, never opens the evidence store or flagged content.

## How to run

1. **Scope.** Every place users write or upload something others can see: posts, comments, pictures, video, names, bios, reviews, messages, link previews. For each: create, edit, import, API and admin paths, then every way it is read. Count the files.
2. **Read every file whole, freely, first.** Note everything wrong with `path:line`. Follow one item from creation to another user's screen, then through an edit, a report, a removal and an appeal.
3. **Then put each question below to every content type**, for what you did not see. Posts being safe says nothing about bios or messages.
4. **Refute.** Drop a note only when you can quote the gate, filter, base query or provider contract that makes it right. In doubt it stays, as `Unconfirmed`.
5. **Print everything that stands**, then ask: what else is wrong that no question named?

## The questions

**!** blocker. *Safe* is what clears it.

**Before others see it**
- S1 ! Which types or write paths have no scan (import, API, admin, mobile, bulk edit)? *Safe:* hidden by default, shown only by a verdict.
- S2 ! Which read path ignores visibility: search index, notification or email text, counts, feed cache, export, direct link, media URL?
- S3 ! Is media checked only by a classifier, with no match against known hashes? Can a good score override a match?
- S4 ! What happens on a scanner error, timeout or unknown answer?
- S5 ! Does an edit, a replaced picture or a changed link target skip the scan? Can a verdict land on a newer version?
- S6 Is a verdict kept for ever, so a new rule or longer hash list never reaches old content?

**Illegal content**
- L1 ! Is a match, or a high child-abuse score without one, deleted, or put into the normal queue? *Safe:* block, evidence, report, locked account.
- L2 ! Can the report be lost: sent once, error swallowed, no receipt kept? Is it the right authority for the kind of content and country?
- L3 Who can open the evidence? Is each view logged? Does a retention job or account deletion remove it early, or never?
- L4 Does such material reach logs, thumbnails, backups, a model provider or a ticket?

**Actions**
- A1 ! Can an action happen with no actor or rule version, no reason, or no record: a direct status update, a script, "system"?
- A2 ! Is there an action with no appeal, automatic removals included? Can the same person decide both?
- A3 Does a reversal really restore: visibility, search, counters, account, followers?
- A4 Is a permanent ban issued by a score alone?
- A5 Does a ban hold: sessions, tokens, sockets, scheduled posts, other accounts?
- A6 Do moderators have more than their area: deleting accounts, reading messages, other tenants? Shared logins?

**Reports**
- R1 ! Can the target learn the reporter: field in a response, free text, time, notification, socket event, data export?
- R2 ! Does a number of reports remove content by itself?
- R3 Is reporting limited per reporter and counted once per target? Can it be used to flood the queue?
- R4 Does anyone see that the queue is late?

**Shadow ban**
- H1 Does a count, error, timing or logged-out view reveal it? Does the law that applies allow it unannounced?

## Report

```
## /audit-moderation: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<content types>   <n> files read
Coverage: <type: create · edit · other writes → scanned by · read paths that respect visibility>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <S1 … H1 | other>  <what goes wrong, for whom, when>. Fix: <in the project's own service>. Verify: <test>
Unconfirmed: <path:line>  <class>  <what is open> · <check or person that settles it>
Classes: S1 <found n | looked, none | N/A why> … H1 · other <n>
## What to do next
```

Every confirmed finding has its own line, low ones too, worst first, each complete by itself. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read. A question of law (who is told, how long it is kept) goes under Unconfirmed, for counsel.
