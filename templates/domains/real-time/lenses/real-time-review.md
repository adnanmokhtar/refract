# Real-time review lens: domain `real-time`

> **Who reads this.** `@operability-reviewer`, when its brief names `lens: .claude/lenses/real-time-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. Follow one message from the database write to the screen, with two server instances and a phone that loses signal. Then ask of each changed connection, join, send and client handler. **!** blocks the merge.

- ! Can anything be handled before authentication finishes? Is a lasting token in the URL?
- ! Cookie authentication: is `Origin` checked?
- ! On each join and message: does the server check this user, role and record, or trust the name sent?
- ! Can this send reach another tenant? Look for sends with no room, and rooms without the tenant.
- ! What happens to an open socket when access is taken away?
- ! Does the event reach clients on another instance?
- ! What if the client reads slowly: does memory grow?
- ! Is it sent before the commit?
- After a reconnect, are missed messages fetched, or silently gone? Is the last number kept per channel?
- Can a live message overtake the replay and make the client skip it?
- Does the screen come right with a message lost, doubled or out of order?
- Is there a heartbeat shorter than the proxy timeout? Check the library's default first.
- Does reconnecting back off with randomness, and send a fresh token?
- Are listeners, timers and subscriptions removed on disconnect and on leaving the page?
- Are connections, joins, message size and rate limited?
- Does a deploy bring everyone back at the same second?

## Refute

Drop it when middleware, the publish service, the adapter or a library default covers it: quote it, with the library version. An admin broadcast is fine when the content has no tenant data. One instance is fine when the deploy files say one and forbid more. Still open: Unconfirmed, with the `/test-realtime` step that settles it. Print every finding; note each question `found` or `looked, none`.
