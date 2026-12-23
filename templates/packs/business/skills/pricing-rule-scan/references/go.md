# Go: GORM + shopspring/decimal or govalues/decimal

- **Money type and default rounding:** shopspring `Round` half away from zero, `RoundBank` half-even; govalues half-even
- **Proration / anchor primitive (safe):** `time.AddDate(0,1,0)` normalises Jan 31 → Mar 3 (candidate)
- **Snapshot shape (safe):** struct fields on the line
