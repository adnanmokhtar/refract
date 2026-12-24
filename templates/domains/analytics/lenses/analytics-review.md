# Analytics lens: domain `analytics`

Read by `@code-reviewer` on top of its own review. Cite `path:line`; name what leaves, or which number is wrong. No written plan or consent model is a finding.

## Checklist

**Before consent**
- What does loading the SDK do by itself: cookies, a page view, a device id?
- Can any call reach a vendor without passing the gate?
- After "no", after a withdrawal, and with a privacy signal set: is it silent?

**What leaves**
- Does each property come from a named list, or from a spread object?
- Email, phone, name, address, IP, token, typed text? In a URL, title, referrer, replay or error text?
- Health, faith, sexuality or debt, in a value or the event name?
- Is the vendor's id for the user random, or your row number?

**Who did it**
- Do user, tenant, role and plan come from the session, never from the payload?
- What joins the anonymous visitor to the user, and what resets it at sign-out?

**Counted once**
- Conversion or money: is the key stable, and unique across all users?
- Can it be sent before the commit, or from browser and server both?
- Can an ad blocker lose it?

**Never in the way**
- Is anything awaited in a request or transaction? Can a vendor's failure reach the user?
- Is the queue bounded, and are drops counted? Are frequent events sampled, with the rate sent?

**Still readable**
- Is the name a literal from the plan? Does a changed meaning get a new version?
- Is a security or admin action recorded only here?
- Is revenue compared with the real orders?

## Severity

- **BLOCKER**: personal data or a secret sent; anything before consent or after a refusal; identity from the client; money or conversion with no stable key; a sensitive fact sent; an awaited call in a request; analytics as the only audit record.
- **HIGH**: event outside the plan; SDK used around the facade; row number as the vendor's id; no sampling on a frequent event.
