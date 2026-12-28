# Feature flag lens: domain `feature-flags`

Read by `@code-reviewer` on top of its own review. Cite the flag and the place that asks. A flag as access control needs the line where nothing else checks. **!** blocks the merge.

- **!** Does it stand where a permission, tenant filter, legal duty or security setting should? Is it really a plan or a customer setting?
- **!** Is the server path closed too, or only the button hidden?
- **!** Is the default the old, safe behaviour? What happens at start-up before the values load?
- **!** Is it asked per row over the network, or in a transaction?
- **!** Owner, end date, one list? Is the key new, never used before?
- **!** A removal: does something still ask for it, an old mobile app too?
- Can one order, job or page get two answers? Do server and browser agree?
- Do colleagues on shared data get the same?
- Can the old path read what the new one wrote?
- Does an off switch stay off after a restart with the service down?
- Would anyone notice that all answers are defaults?
- Are on, off and service-down tested?
- Do names or rules in the browser tell what is not public yet?

A finished flag still in the code is LOW, raised only with harm shown.
