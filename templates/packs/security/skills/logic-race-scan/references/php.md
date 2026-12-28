# logic-race-scan: Laravel

- **Conditional update.** `Account::whereKey($id)->where('bal', '>=', $n)->decrement('bal', $n)` → affected rows. **Lock.** `lockForUpdate()` in `DB::transaction`.
- `firstOrCreate` is a find then an insert; use a unique index with `createOrFirst`, `insertOrIgnore` or `upsert`.
- `intval("abc")` is 0. A test with `withoutMiddleware` proves nothing.
