# logic-race-scan: Spring

- **Conditional update.** `@Modifying @Query("update Account a set a.bal = a.bal - :n where a.id = :id and a.bal >= :n") int debit(…)` → 0 refuses.
- **Row lock.** `@Lock(PESSIMISTIC_WRITE)` finder in `@Transactional`; `@Version`.
- **Unique insert.** Constraint in the migration, catch `DataIntegrityViolationException`.
- `synchronized` and `ConcurrentHashMap` cover one process. An `int` total wraps at 2,147,483,647.
- Role tests: `MockMvc` with `.with(jwt())`.
