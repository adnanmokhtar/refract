# .NET: EF Core

- **Money type and default rounding:** `decimal`; `Math.Round` without `MidpointRounding` is `ToEven`; NodaMoney rounds to the minor unit `ToEven`
- **Proration / anchor primitive (safe):** `DateTime.AddMonths` clamps
- **Snapshot shape (safe):** owned type on the line
