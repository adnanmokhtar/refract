# data-exposure-scan: Spring

- **Error handler.** `@RestControllerAdvice` with `@ExceptionHandler`; custom `ErrorAttributes`. **Debug.** `server.error.include-stacktrace`, `include-message`, `include-exception`, `include-binding-errors`; `on_param` lets any client ask. H2 console on is code execution.
- **Surfaces.** `exposure.include: "*"`: `/actuator/heapdump`, `/env` with values shown, `jolokia`. Use `health,info` or a separate `management.server.port`.
- **Over-returning.** `@JsonIgnore`, record DTOs.
- **Redaction.** `MaskingJsonGeneratorDecorator`, Log4j2 `RewritePolicy`, `@ToString.Exclude`. `spring.mvc.log-request-details=true` and `CommonsRequestLoggingFilter` with payload are sinks.
- **Served folders.** `src/main/resources/{static,public,resources}`.
- **Compare.** `MessageDigest.isEqual`.
