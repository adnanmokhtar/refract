# JVM loggers (SLF4J, Logback, Log4j2)

A trailing throwable (`log.error("failed {}", id, e)`) keeps the stack. The Java agent adds trace ids to MDC. MDC must be cleared after
the request and copied to `@Async` and executors. Lint: PMD `PreserveStackTrace`, `SystemPrintln`; Error Prone
`CatchAndPrintStackTrace`. Capture: Logback `ListAppender`.
