# .NET loggers (ILogger, Serilog)

Pass the exception as the first argument. Analyzers: `CA2254` (template changes per call), `CA2017`, `CA1848` (off by default on
.NET 10, so a clean build proves nothing); set their severity to warning in a scratch copy. Capture: `FakeLogger`.
