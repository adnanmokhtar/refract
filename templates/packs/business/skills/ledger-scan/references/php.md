# PHP: Laravel

- **Immutability / balance controls (safe):** a trigger in a migration's `DB::statement`
- **Mutation shapes (§2 candidates):** `->update()`, `->delete()`, `SoftDeletes` on the entry model
- **Idempotent posting (§3):** `->unique()`, `firstOrCreate` in a transaction
