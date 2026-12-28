# Security pack — stack assumption

The pages assume a password hasher (`argon2id`, or `bcrypt` cost ≥ 12), a JWT or session library that checks signature, `exp`, `iss` and `aud`, a schema validator, a secret manager, and in CI a secret scanner, a SAST tool and a dependency scanner.

## Inline examples in this pack

Examples are NestJS with zod or Passport. Substitute per stack:

| NestJS + Passport (illustrated) | Spring Security (Java) | FastAPI + python-jose | Laravel Sanctum | Django + DRF | Substitution source |
|---|---|---|---|---|---|
| `@UseGuards(JwtAuthGuard)` | `@PreAuthorize("isAuthenticated()")` | `Depends(get_current_user)` | `auth:sanctum` middleware | `IsAuthenticated` permission | auth gate |
| `@Public()` opt-out | `@PermitAll` | route without `Depends` | `Route::get(...)->withoutMiddleware('auth')` | `AllowAny` permission | public-route opt-in |
| `class-validator` DTO | Bean Validation `@Valid` | pydantic `BaseModel` | FormRequest | DRF `Serializer` | input schema |
| `argon2` npm pkg | `BCryptPasswordEncoder` | `passlib.hash.argon2` | `Hash::make` (bcrypt) | `argon2-cffi` | password hash |
| `helmet` middleware | `SecurityFilterChain` headers | `secure` middleware | `secure-headers` package | `django-secure` | security headers |
| `@nestjs/throttler` | Bucket4j / Resilience4j | `slowapi` | `throttle:60,1` | `django-ratelimit` | rate limiter |

The project's own names win: `_extracted-idioms.md` (auth middleware, validator, hasher, secret manager, throttle) and `_extracted-codebase.md § Security`.
