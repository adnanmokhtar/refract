# error-handling-scan: Java, Kotlin

Checked in October 2026: Error Prone 2.50, SpotBugs 4.10, detekt 1.23.

- **§1 to §3:** EP `EmptyCatch`, `CatchAndPrintStackTrace`, `UnusedException`; SpotBugs `DE_MIGHT_IGNORE`, `RV_RETURN_VALUE_IGNORED*`; detekt `SwallowedException`
- **§4:** EP `FutureReturnValueIgnored`; detekt `GlobalCoroutineUsage`
- **§5 to §6:** EP `InterruptedExceptionSwallowed`, `Finally`; detekt `TooGenericExceptionCaught`, `ReturnFromFinally`
- **§7:** EP `StreamResourceLeak`, `LockNotBeforeTry`; SpotBugs `UL_UNRELEASED_LOCK_EXCEPTION_PATH`
- **Proof at run time:** an interrupted-thread test
- `./gradlew compileJava` (Error Prone runs inside the compiler) or `spotbugsMain`.
