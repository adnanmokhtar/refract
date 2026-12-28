# Forms lens: domain `forms`

Read by `@code-reviewer` on top of its own review. Say what someone can send, or what the user loses. Page and handler are read together. **!** blocks the merge.

- **!** Is every rule on the page also on the server, with one schema or two that differ?
- **!** Can role, tenant, owner, status, price or total come from the body?
- **!** May this person change **this** record?
- **!** Two clicks, a retry, the back button: one effect? What holds it, a unique key in the work's own transaction?
- **!** Cookie session: what stops a post from another site?
- **!** Public form: limits by address **and** account? Does the answer tell who has an account?
- **!** Body, text, items, depth: limited before the work?
- Is the key tied to the user, so nobody reads another's answer?
- Missing field and emptied field: treated apart?
- An old page over a newer record: conflict, or silent overwrite?
- Errors per field, typed values kept, focus on the first, said aloud? Unique-index errors turned into words?
- Money, dates and Arabic digits read right?
- Body in a log or error report? Users' HTML cleaned where it is **shown**?
