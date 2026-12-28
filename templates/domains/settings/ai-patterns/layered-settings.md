---
name: layered-settings
description: "Pattern: Layered settings (typed schema, precedence-resolved, validated, cache-safe)"
kind: ai-pattern
---

# Pattern: Layered settings (typed schema, precedence-resolved, validated, cache-safe)

When a value can come from the system, an organisation or a user, and the product changes behaviour by it. Values fixed at deploy come from the environment, read once at start, which stops if one is missing. Gradual release uses flags.

## Declare

```ts
'session.maxHours': def({
  schema: z.number().int().min(1).max(720), default: 168,
  levels: ['org', 'user'], write: 'self', orgWrite: 'org:security:write',
  combine: (org, user) => Math.min(org, user),     // the organisation's value is a ceiling
  visible: 'internal',                             // public | internal | secret
}),
```

`def` refuses a key without `write`. Security keys carry `sensitive: true` and the strict value. A test walks the list: each default passes its own schema, or is `null` for "not set".

## The only reader

`get(key, session)`: refuse a secret; load the rows by tenant and user; per level, "not there" means not set, and a value that fails its schema alerts and gives the strict value for a sensitive key; the user's value goes through `combine`. The browser gets the keys marked public, never the whole object.

**Cache key**: `set:<tenant>:<user>:v<tenant's version>:<key>`. The version is raised in the write's transaction and its cached copy deleted **after** the commit, so one change drops every user's value. Clearing by prefix is a trap: `t1` also matches `t10`. Between commit and delete the old value lives a moment: fine for a theme. For a security key read the database.

## The only writer

`set(key, raw, target, session, seenVersion)`: the level is allowed for this key; same tenant, right permission, own user; a recent sign-in for sensitive keys, and the other admins are told (sign-in policy, retention, payout account, webhook address); schema; then in one transaction lock, refuse if the version is not the one seen, save, record from and to (secrets as "changed"). `UNSET` deletes the row, so the level inherits again. A form saves only the changed keys.

**Secrets** have their own reader, called where the secret is used, which decrypts and does not cache. The API returns `{ set: true, updatedAt }`. Showing the last four is fine for a long key, not for a short password.

**The past** keeps its own copy: tax, price and terms are written onto the invoice, not worked out from today's setting.

## New key

1. Add it with its default and permission.
2. If it changes behaviour, write a row for each existing organisation with **what happens today**. New ones get the default.
3. Tell customers, then tighten on a date the product owner chose.

Prove: the same key for users of two tenants, straight after each other; a user sets 720 hours under an organisation limit of 8 and gets 8; `"false"`, `-1` or an unknown key is refused; two admins save the same form, the second is told; a known secret is absent from everything the API returns; changed on one instance, read on the other.
