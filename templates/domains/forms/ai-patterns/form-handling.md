---
name: form-handling
description: "Pattern: form handling with one schema on both sides, named fields, one effect per submission, and errors per field"
kind: ai-pattern
---

# Pattern: form handling

For anything a person sends that changes data: server action, JSON call or classic form alike.

**Server, in order**: body limit and forged-post check for every route → a strict schema shared with the page (unknown field: refused, not dropped in silence) → errors per field, messages and never values → one transaction: claim the key, update with id, tenant and **version** in the `WHERE`, finish the key with the answer.

- **Claim** inserts with `UNIQUE (user_id, form, key)` and a hash of the body. A second click waits for the first to commit, then gets its answer; the same key with another body is a 409. Without `user_id`, one user reads another's answer. Looking the key up, working, then saving it lets two clicks pass together.
- **Zero rows changed** (a stale version) must throw: a return would commit the claim and burn the key. If the work fails, the claim goes with it and the user can try again.
- **Work outside the database** (a card charge) cannot sit in that transaction: save the order as "paying", commit, charge with the same key, save the result.
- **`undefined` is not written**, `""` clears. A small form that saves a missing `phone` as empty wipes a field it did not show.
- **Forged posts**: the framework's own protection, a check of `Sec-Fetch-Site` or `Origin`, or a token bound to the session. An API with only a bearer token needs none.
- **Money, dates and digits** in the user's way (`1.234,50`, Arabic digits, time zone) become one exact form.
- **On the page**: a new key after a success, not after an error. The button is busy and stays in reach. Values survive an error and an expired session. Messages join their field (`aria-describedby`, `aria-invalid`), are said aloud, focus moves to the first; check when the user leaves a field, not at the first letter.
- **Database refusals** (email taken) come back as field errors, except where that tells a stranger who has an account.
- **Users' HTML** is cleaned where it is shown: that also holds for old rows and other writers.
- **Robots**: limits and a hidden field people never see; answer a caught robot as if it had worked. A challenge when that is not enough.
- **Long forms**: a draft per step on the server, and the whole checked again at the end, since steps can be skipped.

A file goes the way of `ai/patterns/presigned-upload.md`.
