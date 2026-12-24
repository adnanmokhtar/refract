---
name: form-handling
description: "Pattern: form handling with one schema on both sides, named fields, one effect per submission, and errors per field"
kind: ai-pattern
---

# Pattern: form handling

**Use it** for anything a person sends that changes data. **Not** for a search form (check and limit its values, no more), or a webhook, where a signature takes the place of the session.

```ts
// profile.schema.ts: read by the page and by the server.
export const ProfileForm = z.strictObject({                         // unknown field: refused, not dropped in silence
  displayName: z.string().trim().min(1).max(80),
  email: z.string().trim().toLowerCase().max(254).pipe(z.email()),
  bio: z.string().max(2_000).optional(),                            // missing = leave; "" = clear
  tags: z.array(z.string().trim().max(40)).max(20).optional(),
  version: z.number().int(),                                        // the record as it was opened
});

// Server. Body limit and forged-post check have run already, for every route.
async function updateProfile(session: Session, raw: unknown, key: string) {
  const parsed = ProfileForm.safeParse(raw);
  if (!parsed.success) return { status: 422, fieldErrors: byField(parsed.error) };   // messages, never values
  const { version, ...input } = parsed.data;

  return db.transaction(async (tx) => {
    const before = await submissions.claim(tx, { userId: session.userId, form: "profile", key, hash: hashOf(raw) });
    if (before) return before.hash === hashOf(raw) ? before.result : { status: 409, error: "key_used" };

    const changed = await users.update(tx,
      { id: session.userId, tenantId: session.tenantId, version },  // from the session, never from the form
      { displayName: input.displayName, email: input.email, bio: input.bio, tags: input.tags });   // undefined is not written
    if (changed === 0) throw new ChangedMeanwhile();                // answered as 409; a return would keep the claim and burn the key

    const result = { status: 200, version: version + 1 };
    await submissions.finish(tx, { userId: session.userId, form: "profile", key }, result);   // same transaction: both or neither
    return result;
  });
}
```

`claim` inserts with `UNIQUE (user_id, form, key)`. A second click waits for the first to commit, then gets its answer. If the work fails, the claim goes with it and the user can try again. Without `user_id` in the key, one user could read another's answer.

Work outside the database (a card charge) cannot sit in that transaction: save the order as "paying", commit, charge with the same key, then save the result.

## On the page

- Make the key when the form opens; make a new one after a success, not after an error.
- Show the button as busy and keep it in reach. Keep all values after an error or an expired session.
- Join each message to its field (`aria-describedby`, `aria-invalid`), say it aloud, move to the first. Check a field when the user leaves it, not at the first letter.
- Database refusals (email taken) come back as field errors too, except where that tells a stranger who has an account.

## The choices

- **Clean HTML when shown** or when stored? When shown always holds, also for old rows and other writers. Cleaning at saving is an extra.
- **Robot check.** Start with limits and a hidden field that people never see. Answer a caught robot as if it had worked. Add a challenge when that is not enough.
- **Long forms.** Save a draft per step on the server, and check the whole again at the end: steps can be skipped.

## What goes wrong

| Seen | What it does |
|---|---|
| key looked up, then the work, then the key saved | two clicks pass together |
| second click while the first runs gets `200, null` | the page shows a success that is not one |
| `body.price` | the user names the price |
| missing `phone` saved as empty | a small form wipes a field it did not show |
| unique index error as a 500 | "something went wrong" for a used email |

Rule: `.claude/rules/forms-discipline.md`.
