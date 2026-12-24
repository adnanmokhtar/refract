# Rules and commands that find hidden errors: Java and Kotlin

Read the installed version and the enabled rules first; these were checked in October 2026: Error Prone 2.50, SpotBugs 4.10, detekt 1.23. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** EP `EmptyCatch`, `CatchAndPrintStackTrace`, `UnusedException`; SpotBugs `DE_MIGHT_IGNORE`, `RV_RETURN_VALUE_IGNORED*`; detekt `SwallowedException`
- **§4 async:** EP `FutureReturnValueIgnored`; detekt `GlobalCoroutineUsage`
- **§5 to §6 catch-all, cause, finally:** EP `InterruptedExceptionSwallowed`, `Finally`; detekt `TooGenericExceptionCaught`, `ReturnFromFinally`
- **§7 paired state:** EP `StreamResourceLeak`, `LockNotBeforeTry`; SpotBugs `UL_UNRELEASED_LOCK_EXCEPTION_PATH`
- **Runtime hook (proof):** an interrupted-thread test

- `./gradlew compileJava` (Error Prone runs inside the compiler) or `spotbugsMain`.
