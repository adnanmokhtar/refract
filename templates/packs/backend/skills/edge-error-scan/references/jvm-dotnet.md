# JVM and .NET: what answers when nothing handles the error

**Spring Boot.** Without `@RestControllerAdvice` errors get Boot's `/error` JSON. `@ExceptionHandler(Exception.class)` also catches `ResponseStatusException` and the MVC exceptions, unless the advice extends `ResponseEntityExceptionHandler` or handles them first. ORM classes: `EntityNotFoundException`, `EmptyResultDataAccessException`, `DataIntegrityViolationException`, `OptimisticLockingFailureException`.
**ASP.NET Core.** `[ApiController]` sends its own 400 before the action runs; `InvalidModelStateResponseFactory` changes it. Handlers: `UseExceptionHandler`, `IExceptionHandler`, `AddProblemDetails`. EF Core: `DbUpdateException`, `DbUpdateConcurrencyException`.
**An upstream's status.** An uncaught `HttpClientErrorException` or `WebClientResponseException` is a 500; an advice that copies its status passes the provider's 401 on. The same for `HttpRequestException.StatusCode`.
