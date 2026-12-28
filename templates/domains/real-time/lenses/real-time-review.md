# Real-time review lens: domain `real-time`

Read by `@operability-reviewer` on top of its own review; `/test-realtime` uses it too. Follow one message from the database write to the screen, with two server instances and a phone that loses signal. **!** blocks the merge.

- **!** Can anything be handled before authentication finishes? A lasting token in the URL?
- **!** Cookie authentication: is `Origin` checked?
- **!** On each join and message: does the server check this user, role and record, or trust the name sent?
- **!** Can this send reach another tenant? Look for sends with no room, and rooms without the tenant.
- **!** What happens to an open socket when access is taken away?
- **!** Does the event reach clients on another instance?
- **!** The client reads slowly: does memory grow?
- **!** Is it sent before the commit?
- After a reconnect, are missed messages fetched, or silently gone? Is the last number kept **per channel**?
- Can a live message overtake the replay and make the client skip it?
- Is the screen right with a message lost, doubled or out of order?
- Heartbeat shorter than the proxy timeout? Check the library's default.
- Does reconnecting back off at random, with a fresh token?
- Are listeners and timers removed on leaving the page?
- Are connections, joins, message size and rate limited?
- Does a deploy bring everyone back at the same second?

One instance is fine only when the deploy files say one and forbid more. An admin broadcast is fine without tenant data.
