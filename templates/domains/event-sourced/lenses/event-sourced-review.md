# Event store lens: domain `event-sourced`

Read by `@operability-reviewer` on top of its own review. A written event stays for ever: "nobody uses it yet" clears nothing. With the distributed-systems pack, take version checks and contract rows from `event-contract-scan`. **!** blocks the merge.

- **!** What changed in an existing event: a field renamed, removed, made required, given a new meaning? Is there a pure upcaster, tested on real old events?
- **!** Can one person's data in it be destroyed?
- **!** Is the expected version passed, and enforced by a unique index? What happens on a clash?
- **!** Can anything update, delete or truncate the log: the role, a migration, a script?
- **!** The same event twice: same rows? Do rows and position move in one transaction, one runner per view?
- **!** Clock, random value, outside call or another view inside a view?
- **!** Can a slow writer's event be passed over?
- **!** Does a mail or payment hang on something a rebuild runs?
- **!** Is the rebuild from zero tested? How long does it take, and what do readers see?
- Does the event hold what a reader needs later (the price then), or must someone look it up?
- Tenant, actor, cause and shape number in it?
- Are two streams changed in one step, or a hard rule decided from a view?
- Do snapshots carry a shape number? Is one plus the rest a full load?
- Does a screen read the log directly? Does the user see that a view is behind?
