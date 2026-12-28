# data-exposure-scan: Spring

- `server.error.include-stacktrace`, `include-message`, `include-binding-errors`; `on_param` lets any client ask. H2 console on is code execution.
- `exposure.include: "*"`: `/actuator/heapdump`, `/env` with values shown, `jolokia`. Use `health,info` or a separate `management.server.port`.
- Redaction: `MaskingJsonGeneratorDecorator`, Log4j2 `RewritePolicy`, `@ToString.Exclude`. `spring.mvc.log-request-details=true` and `CommonsRequestLoggingFilter` with payload are sinks.
- Compare: `MessageDigest.isEqual`.
