# .NET tracing

`Task.Run` and `new Thread` carry `Activity.Current`; `ExecutionContext.SuppressFlow()` and `ThreadPool.UnsafeQueueUserWorkItem` do
not. `StartActivity(...)` belongs in `using`. `AddOpenTelemetry().WithTracing(...)` disposes on shutdown; a manual
`Sdk.CreateTracerProviderBuilder()` must be disposed. Exporter for tests: `AddInMemoryExporter(list)`.
