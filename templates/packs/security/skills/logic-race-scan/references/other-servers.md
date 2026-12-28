# logic-race-scan: Go, Laravel and Rails

## Go

- **Conditional update.** `RowsAffected()` must be read; GORM `Where("bal >= ?", n).Update("bal", gorm.Expr("bal - ?", n))`. **Lock.** `clause.Locking{Strength: "UPDATE"}`.
- GORM `FirstOrCreate` is a find then an insert; use `clause.OnConflict{DoNothing: true}`.
- `sync.Mutex`, `sync.Map` and `rate.NewLimiter` cover one process.

## Laravel

- **Conditional update.** `Account::whereKey($id)->where('bal', '>=', $n)->decrement('bal', $n)` → affected rows. **Lock.** `lockForUpdate()` in `DB::transaction`.
- `firstOrCreate` is a find then an insert; use a unique index with `createOrFirst`, `insertOrIgnore` or `upsert`.
- `intval("abc")` is 0. A test with `withoutMiddleware` proves nothing.

## Rails

- **Conditional update.** `where(id:).where('bal >= ?', n).update_all(['bal = bal - ?', n])` → count. **Lock.** `record.with_lock { … }`, `lock_version`.
- `find_or_create_by` and `validates uniqueness` are reads; use `add_index …, unique: true` with `create_or_find_by`.
- `"abc".to_i` is 0.
