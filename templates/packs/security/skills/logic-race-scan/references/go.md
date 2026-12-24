# logic-race-scan: Go

- **Conditional update.** `tx.ExecContext(ctx, "UPDATE … AND bal >= $1", …)` → `RowsAffected()`; GORM `Where("bal >= ?", n).Update("bal", gorm.Expr("bal - ?", n))`.
- **Row lock.** `FOR UPDATE` in a `sql.Tx`; `clause.Locking{Strength: "UPDATE"}`.
- **Unique insert.** `ON CONFLICT DO NOTHING`; `clause.OnConflict{DoNothing: true}`. GORM `FirstOrCreate` is a find then an insert.
- `sync.Mutex`, `sync.Map` and `rate.NewLimiter` cover one process.
