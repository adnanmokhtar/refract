# logic-race-scan: Rails

- **Conditional update.** `where(id:).where('bal >= ?', n).update_all(['bal = bal - ?', n])` → count. **Lock.** `record.with_lock { … }`, `lock_version`.
- `find_or_create_by` and `validates uniqueness` are reads; use `add_index …, unique: true` with `create_or_find_by`.
- `"abc".to_i` is 0.
