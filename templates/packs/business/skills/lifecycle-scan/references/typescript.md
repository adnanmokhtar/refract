# TypeScript / JS: NestJS + MikroORM / Prisma / TypeORM / Drizzle, Express, raw SQL in template strings

- **Declaration:** `enum XStatus {}`, `type XStatus = 'a' | 'b'`, `const X_STATUSES = [...] as const` (+ `typeof … [number]`, spreads, enum members), `const XStatus = { A: 'a' } as const`, class-property and `@Property({ default })` defaults
- **Declared edges:** `*TRANSITIONS*` / `*REVERSALS*` / `ALLOWED_*` / `NEXT_*` objects of lists (`[]` = declared terminal); XState `createMachine({ states })` with `target` and `type: 'final'`
- **Writes the script reads:** `x.status =`, `this._status =`, `{ status: 'paid' }` in create / update payloads (a key inside `where:` / `find…(` / a type union is a predicate), `nativeUpdate(E, { id, status: 'a' }, { status: 'b' })` (the first key guards the second)
