# JVM and .NET schedulers and queues: defaults

**Spring.** `@Scheduled` waits for its own last run on platform threads; with `spring.threads.virtual.enabled=true` a `fixedRate` method can overlap itself (`fixedDelay` cannot). `cron` without `zone` uses the JVM zone. An `@Async void` throw goes only to the uncaught handler's log. Nothing is stored across a restart.
**Quartz.** Overlaps unless `@DisallowConcurrentExecution`. With no misfire instruction the smart policy fires once now. Objects in a `JobDataMap` are serialized copies.
**ShedLock** stops other replicas; it covers the same process only while the lock outlives the run.
**Hangfire.** Ten retries by default; arguments are stored as JSON, so a renamed method or parameter breaks jobs already queued; a recurring job can overlap without `DisableConcurrentExecution`; the zone is UTC unless given. **Quartz.NET** as Quartz. A `BackgroundService` that throws stops the host.
