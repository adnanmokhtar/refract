# Feature flag lens: domain `feature-flags`

Read by `@code-reviewer` on top of its own review. Cite the flag and `path:line` of the place that asks. A flag as access control needs the line where nothing else checks.

## Checklist

**What it decides**
- Does it stand where a permission, tenant filter, legal duty or security setting should? Does another check hold when it is wrong?
- Is it really a plan or a customer setting?
- Is the server path closed too, or only the button hidden?

**When the service is away**
- What is the default here? Is it the old, safe behaviour?
- What happens at start-up before the values load? Does an off switch stay off after a restart?
- Would anyone notice that all answers are defaults?

**The answer**
- Is it asked once per request, or per row, or in a transaction?
- Can one order, job or page get two answers?
- Is the group picked by a stable id? Do colleagues on shared data get the same?
- Do server and browser agree?

**On, then off**
- Can the old path read what the new one wrote?
- Are on, off and service-down tested?

**The end**
- Owner, end date, one list? Is the key new?
- At 100 percent for over 14 days? Are both branches the same?
- Does a removal take the losing branch, the `if`, the tests and the entry? Does something still ask for it?

**The vendor**
- Server key in the browser? Names or rules that tell a secret? Email or name sent?
- Are production changes recorded?

## Severity

- **BLOCKER**: flag as permission, tenant, legal or security control; default on the unsafe side; server key in the browser; asked per row over the network; new flag with no owner or end; still asked after removal.
- **HIGH**: two answers in one flow; unstable group; no way back for written data; off switch that can turn itself on; defaults nobody counts.
- **LOW**: finished flag still in the code. Raise it only with harm shown.
