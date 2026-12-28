# logic-race-scan: Spring

- **Conditional update.** `@Modifying @Query("update Account a set a.bal = a.bal - :n where a.id = :id and a.bal >= :n") int debit(…)` → 0 refuses. **Lock.** `@Lock(PESSIMISTIC_WRITE)` inside `@Transactional`; `@Version`.
- `synchronized` and `ConcurrentHashMap` cover one process. An `int` total wraps at 2,147,483,647.
