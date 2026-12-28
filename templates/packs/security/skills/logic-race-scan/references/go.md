# logic-race-scan: Go

- **Conditional update.** `RowsAffected()` must be read; GORM `Where("bal >= ?", n).Update("bal", gorm.Expr("bal - ?", n))`. **Lock.** `clause.Locking{Strength: "UPDATE"}`.
- GORM `FirstOrCreate` is a find then an insert; use `clause.OnConflict{DoNothing: true}`.
- `sync.Mutex`, `sync.Map` and `rate.NewLimiter` cover one process.
