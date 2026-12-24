---
name: layered-settings
description: "Pattern: Layered settings (typed schema, precedence-resolved, validated, cache-safe)"
kind: ai-pattern
---

# Pattern: Layered settings (typed schema, precedence-resolved, validated, cache-safe)

**Use it** when a value can come from the system, an organisation or a user, and the product changes behaviour by it.

**Not** for values fixed at deploy (environment, read once at start), gradual release (flags), or a user's data that nothing else reads (a normal column).

## Declare

```ts
export const SETTINGS = {
  'ui.theme': def({
    schema: z.enum(['light', 'dark', 'system']), default: 'system',
    levels: ['org', 'user'], write: 'self', visible: 'public',
  }),
  'security.requireMfa': def({
    schema: z.boolean(), default: true,              // existing organisations: see "New key"
    levels: ['org'], write: 'org:security:write', visible: 'internal', sensitive: true,
  }),
  'session.maxHours': def({
    schema: z.number().int().min(1).max(720), default: 168,
    levels: ['org', 'user'], write: 'self', orgWrite: 'org:security:write',
    combine: (org, user) => Math.min(org, user),     // the organisation's value is a ceiling
    visible: 'internal',
  }),
  'smtp.password': def({
    schema: z.string().min(1), default: null,
    levels: ['org'], write: 'org:integrations:write', visible: 'secret',
  }),
} as const;
```

`def` refuses a key without `write`. A test walks the list: each default passes its own schema, or is `null` for "not set".

## Example: the only reader and the only writer

```ts
async function get<K extends Key>(key: K, who: Session): Promise<Value<K>> {
  const d = SETTINGS[key];
  if (d.visible === 'secret') throw new UseSecretReader(key);      // never cached, never general
  const load = () => rows.forKey(key, who.tenantId, who.userId);   // WHERE tenant_id = $1 …
  const stored = await cache.through(`set:${who.tenantId}:${who.userId}:v${await version(who.tenantId)}:${key}`, load);

  const at = (level: Level) => {
    if (!d.levels.includes(level) || !(level in stored)) return undefined; // not set
    const p = d.schema.safeParse(stored[level]);
    if (p.success) return p.data;
    alert('setting_unreadable', { key, tenant: who.tenantId });
    return d.sensitive ? d.strict ?? d.default : undefined;
  };
  const org = at('org') ?? d.default;
  const user = at('user');
  return user === undefined ? org : d.combine ? d.combine(org, user) : user;
}

async function set<K extends Key>(key: K, raw: unknown, target: Target, who: Session, seen: number) {
  const d = SETTINGS[key];
  if (!d.levels.includes(target.level)) throw new WrongLevel(key);
  await authorize(who, d, target);                                 // same tenant, right permission, own user
  if (d.sensitive) requireRecentSignIn(who);
  const value = raw === UNSET ? UNSET : d.schema.parse(raw);       // UNSET deletes the row: inherit again

  await db.tx(async (tx) => {
    const old = await tx.settings.lock(key, target);
    if ((old?.version ?? 0) !== seen) throw new ChangedMeanwhile();
    await tx.settings.save(key, target, d.visible === 'secret' && value !== UNSET ? await vault.encrypt(value) : value);
    await tx.audit.add({ key, target, by: who.userId, from: shown(d, old?.value), to: shown(d, value) });
    await tx.settings.bumpVersion(target.tenantId);
  });
  await cache.delete(`setver:${target.tenantId}`);                 // after the commit
}
```

The tenant's version is part of the key, so one change drops every user's cached value without a search by prefix (a prefix `t1` also matches `t10`). Between commit and delete the old value lives a moment: fine for a theme. For a security key read the database.

**Secrets** have their own reader, called where the secret is used, which decrypts and does not cache. The API returns `{ set: true, updatedAt }`. Showing the last four is fine for a long key, not for a short password.

## New key

1. Add it with its default and permission.
2. For keys that change behaviour, write a row for each existing organisation with **what happens today**. New ones get the default.
3. Tell customers, then tighten on a date the product owner chose.

## Prove it

- Same key, user A and B in two tenants, straight after each other: each their own.
- A user sets 720 hours under an organisation limit of 8: gets 8.
- `"false"`, `-1` or an unknown key: refused, nothing stored.
- Member of tenant A writes with tenant B's id: refused.
- Two admins save the same form: the second is told.
- Read all settings through the API and search the answer for a known secret: absent.
- Change on one instance, read on the other.
