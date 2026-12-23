# JVM tracing

`-javaagent:opentelemetry-javaagent.jar` (Dockerfile, `JAVA_TOOL_OPTIONS`, manifest) instruments executors and puts ids in MDC, which
clears class 1. Without it: `Context.taskWrapping(executor)` or `Context.current().wrap(...)`; Kotlin `GlobalScope` needs
`asContextElement()`. `span.end()` belongs in `finally`.
