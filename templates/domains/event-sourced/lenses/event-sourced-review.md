# Event store lens: domain `event-sourced`

Read by `@operability-reviewer` on top of its own review. Cite `path:line`. A written event stays for ever: "nobody uses it yet" clears nothing. With the distributed-systems pack, take version checks and contract rows from `event-contract-scan`.

## Checklist

**The event**
- Does the name say what happened, in the past?
- Does it hold what a reader needs later, or must someone look it up?
- Tenant, time, actor, cause, shape number?
- Personal data in it: can one person's part be destroyed?

**Old events**
- What changed in an existing event: a field renamed, removed, made required, given a new meaning?
- Is there a pure function from old to new, tested on real old events?

**Writing**
- Is the expected version passed and enforced by a unique index? What happens on a clash?
- Can anything update, delete or truncate the log: the role, a migration, a script?
- Are two streams changed in one step? Is a hard rule decided from a view?

**Views**
- The same event twice: same rows?
- Clock, random value, outside call or another view inside?
- Do rows and position move in one transaction? One runner?
- Can a slow writer's event be passed over?
- What happens with an unknown type: stop, or lost?
- Does a mail or payment hang on something a rebuild runs?

**Rebuild**
- Is there a test from zero? How long does it take, what do readers see?
- Do snapshots carry a shape number? Is one plus the rest a full load?

**Reading**
- Does a screen or report read the log directly? Does the user see that a view is behind?

## Severity

- **BLOCKER**: stored event changed; old shape no longer readable; no version check; view not repeatable or asking outside; event passed over; effects run again by a rebuild; screen reading the log; new view with no rebuild test; personal data with no way to erase.
- **HIGH**: snapshot without a shape number; no cause or correlation; slow load with no snapshot; rebuild time unknown.
