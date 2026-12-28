---
name: feature-flag
description: "Pattern: feature flags behind one typed door, with a safe default, one answer per request, and a removal date"
kind: ai-pattern
---

# Pattern: feature flag

To ship code before it is switched on, open it step by step, or switch off a risky path fast. Not when a plain deploy and a quick way back do the job.

**One checked-in list** (`kind`: release, experiment or off-switch; owner, end, default) whose keys are a type, so a wrong key does not compile; the service holds only the state. **One door** knows the vendor. When the vendor answers with the default because it failed, the door counts it and gives the last known global value from your own store, else the default. Permission is checked first, on its own; the flag only chooses the way.

- **The off switch** needs that last known value: switched off in an incident, then the process restarts while the service is down, and a default of "on" turns it on again. Try it from time to time.
- **Start-up** waits for the first load with a limit (`THR-RES-TIMEOUT`), then starts with last known values.
- **One answer per request**, kept in a map and written into the job's payload; the job does not ask again.
- **Steps**: your own team, one friendly customer, then 1, 5, 25, 50, 100 percent. Before each, look at errors and the business number you wrote down. A step too small to show an error proves nothing.
- **The end**: at 100 percent book the removal, within 14 days: losing branch, `if`, tests, entry. Delete the key at the vendor when no running version asks for it, old mobile apps too. Never use an old key again.
- **Whole tenants or users.** When one user's new screen writes what a colleague's old screen reads, switch the whole tenant.
- **Server or browser.** Decide on the server and send the answer with the page: two deciders flicker and differ. The server key, and names that tell a secret, stay out of the browser; send the vendor an id, not an email.
- **Changing the database under a flag**: add first, write both, read by flag, remove last (`ai/patterns/migrations.md`).
- **Two flags in one place** give four ways to test: name the ones that may not meet, or join them.
- **A change of a production flag is a deploy**: recorded.

Experiments: `ai/patterns/experiment-assignment.md`.
