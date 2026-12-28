---
description: "Audits content moderation, user reports, bans and trust and safety, for example before posts, comments, uploads or chat go public: content served unscanned, illegal content deleted unreported, exposed reporters. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-moderation [<content type or path>]

Finds how harmful content could reach people, and how the moderation system itself could harm them. Reads code only: takes no action, runs no scanner, never opens the evidence store or flagged content.

List every place users write something others can see: posts, comments, pictures, video, names, bios, reviews, messages, link previews. For each: create, edit, import, API and admin paths, then every way it is read. Follow one item from creation to another user's screen, then through an edit, a report, a removal and an appeal. Then put each question to every type: posts being safe says nothing about bios. A finding falls only to a quoted gate, filter, base query or provider contract; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Before others see it**
- S1 ! Which types or write paths have no scan (import, API, admin, mobile, bulk edit)? Safe: hidden by default, shown only by a verdict.
- S2 ! Which read path ignores visibility: search index, notification or email text, counts, feed cache, export, direct link, media URL?
- S3 ! Media checked only by a classifier, with no known-hash match? Can a good score override a match?
- S4 ! A scanner error, timeout or unknown answer?
- S5 ! Does an edit, a replaced picture or a changed link target skip the scan? Can a verdict land on a newer version?
- S6 Is a verdict kept for ever, so a longer hash list never reaches old content?

**Illegal content**
- L1 ! Is a match, or a high child-abuse score without one, deleted, or put into the normal queue? Safe: block, evidence, report, locked account.
- L2 ! Can the report be lost: sent once, error swallowed, no receipt kept? Is it the right authority for the kind of content and country?
- L3 Who can open the evidence? Is each view logged? Does a retention job or account deletion remove it early, or never?
- L4 Does such material reach logs, thumbnails, backups, a model provider or a ticket?

**Actions**
- A1 ! An action with no actor or rule version, no reason, or no record: a direct status update, a script, "system"?
- A2 ! An action with no appeal, automatic removals included? Can the same person decide both?
- A3 Does a reversal restore visibility, search, counters, account, followers?
- A4 A permanent ban by a score alone?
- A5 Does a ban hold: sessions, tokens, sockets, scheduled posts, other accounts?
- A6 Do moderators have more than their area: deleting accounts, reading messages, other tenants? Shared logins?

**Reports**
- R1 ! Can the target learn the reporter: field in a response, free text, time, notification, socket event, data export?
- R2 ! Does a number of reports remove content by itself?
- R3 Limited per reporter, counted once per target? Can it flood the queue?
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

A line per finding, low ones too, worst first. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read. A question of law (who is told, how long it is kept) goes under Unconfirmed, for counsel.
