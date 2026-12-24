# Ruby: Rails

- **Immutability / balance controls (safe):** `readonly?` returning true after create; a trigger in `structure.sql`
- **Mutation shapes (§2 candidates):** `update`, `update_column(s)`, `update_all`, `destroy`, `delete_all`
- **Idempotent posting (§3):** `add_index …, unique: true`
