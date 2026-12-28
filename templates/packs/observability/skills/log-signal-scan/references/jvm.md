# JVM loggers (SLF4J, Logback, Log4j2)

The Java agent adds trace ids to MDC. MDC is cleared after the request and copied to `@Async` and executors. Lint: PMD `PreserveStackTrace`, `SystemPrintln`; Error Prone `CatchAndPrintStackTrace`. Capture: Logback `ListAppender`.
