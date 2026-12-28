# Backend pack — stack assumption

The pages assume layers (a framework-free domain, use cases on ports, adapters outside), dependency injection, a repository in front of the data, a validated DTO at each boundary, one shared HTTP client and a structured logger.

## Inline examples in this pack

Examples are NestJS with TypeScript. Substitute per stack:

| NestJS + TS (illustrated) | Spring Boot (Java/Kotlin) | FastAPI (Python) | Laravel (PHP) | Substitution source |
|---|---|---|---|---|
| `@Injectable()` | `@Component` / `@Service` | `Depends(...)` | `App\Container` binding | DI marker |
| `@Controller('foo')` | `@RestController` | `APIRouter()` | `Route::resource` | HTTP router |
| `@Get(':id')` + DTO | `@GetMapping("/{id}")` | `@router.get("/{id}")` | `Route::get` | endpoint declaration |
| `class FooDto` (class-validator) | record + Bean Validation | `class FooSchema(BaseModel)` | Form Request | DTO + validation |
| `Repository<T>` | `JpaRepository<T, ID>` | SQLAlchemy session | Eloquent model | repository pattern |
| `Result<T, E>` envelope | sealed exceptions | `Result[T, E]` (returns) | exceptions | error contract |
| `HttpModule` / Axios | `RestTemplate` / `WebClient` | `httpx.AsyncClient` | Guzzle | outbound HTTP |
| `Logger` (NestJS) | `Logger` (slf4j) | `logging.getLogger` | `Log::` | structured logger |

The project's own names win: `_extracted-idioms.md` (base classes, decorators, helpers) and, in a port, `ai/migration/_v2-anchors.md` (layers, error envelope, transactions).
