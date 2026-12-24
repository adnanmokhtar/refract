# logic-race-scan: Laravel

- **Conditional update.** `Account::whereKey($id)->where('bal', '>=', $n)->decrement('bal', $n)` → affected rows.
- **Row lock.** `lockForUpdate()` in `DB::transaction`.
- **Unique insert.** Unique index with `createOrFirst`, `insertOrIgnore` or `upsert`. `firstOrCreate` is a find then an insert.
- `intval("abc")` is 0. Role tests: `actingAs($user)->postJson(…)->assertForbidden()`; `withoutMiddleware` proves nothing.
