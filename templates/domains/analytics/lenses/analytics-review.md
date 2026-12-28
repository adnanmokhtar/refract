# Analytics lens: domain `analytics`

Read by `@code-reviewer` on top of its own review. Name what leaves, or which number is wrong. No written plan or consent model is a finding. **!** blocks the merge.

- **!** What does loading the SDK do by itself, before consent: cookies, a page view, a device id?
- **!** After "no", after a withdrawal, and with a privacy signal set: is it silent?
- **!** Email, phone, name, token or typed text in a URL, title, referrer, replay or error text?
- **!** Health, faith, sexuality or debt, in a value or in the event's name?
- **!** Do user, tenant, role and plan come from the session?
- **!** Conversion or money: is the key stable, and unique across **all** users?
- **!** Is anything awaited in a request or transaction?
- **!** Is a security or admin action recorded only here?
- Can it be sent before the commit, or from browser and server both? Can an ad blocker lose it?
- What joins the anonymous visitor to the user, and what resets it at sign-out?
- Is the vendor's user id random, or your row number?
- Is the queue bounded, with drops counted? Are frequent events sampled, with the rate sent?
- Does a changed meaning get a new version? Is revenue compared with the real orders?
