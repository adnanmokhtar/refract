# .NET tracing

`Task.Run` and `new Thread` carry `Activity.Current`; `ExecutionContext.SuppressFlow()` and `ThreadPool.UnsafeQueueUserWorkItem` do not. `AddOpenTelemetry().WithTracing(...)` disposes on shutdown; a manual `Sdk.CreateTracerProviderBuilder()` must be disposed. Tests: `AddInMemoryExporter(list)`.
