# Forms lens: domain `forms`

Read by `@code-reviewer` on top of its own review. Cite `path:line`; say what someone can send, or what the user loses. Read page and handler together. "The form checks it" and "it is behind sign-in" clear nothing.

## Checklist

**What the server takes**
- Is every field checked again on the server? Same schema, or two that differ?
- Named fields, or the whole body into the model?
- Can role, tenant, owner, status, price or total come from the body?
- May this person change this record?
- Missing field and emptied field: treated apart?

**How often**
- Two clicks, a retry, the back button: one effect? What holds that: a unique key in the same transaction?
- Is the key tied to the user, and passed to the payment provider?
- An old page over a newer record: conflict, or silent overwrite?

**Who sends it**
- Cookie session: what stops a post from another site?
- Public form: limits by address and by account, a check for robots?
- Does the answer tell who has an account?

**How much**
- Body, text, items, depth: limited before the work?

**What comes back**
- Errors per field, values kept, focus on the first, said aloud?
- Unique-index and conflict errors turned into words?
- Money, dates and Arabic digits read right?

**Where it goes**
- Users' HTML cleaned where it is shown?
- Body in a log or error report? File checked here, not by the upload path?

## Severity

- **BLOCKER**: no server check; whole body bound, or a privileged field taken; another's record; double charge or record; forged post on a cookie session; users' HTML shown raw; public form with no limit; unlimited list worked through.
- **HIGH**: missing field wipes data; silent overwrite; body in a log; one general error, input lost; two schemas that differ; file checked by its name.
