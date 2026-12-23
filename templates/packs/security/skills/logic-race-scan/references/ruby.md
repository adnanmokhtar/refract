# logic-race-scan: Rails

- **Conditional update.** `where(id:).where('bal >= ?', n).update_all(['bal = bal - ?', n])` → count.
- **Row lock.** `record.with_lock { … }`, `Model.lock.find(id)`, `lock_version`.
- **Unique insert.** `add_index …, unique: true` with `create_or_find_by` or `insert_all(unique_by:)`. `find_or_create_by` and `validates uniqueness` are reads.
- `"abc".to_i` is 0. Role tests: request specs with `sign_in` per role.
