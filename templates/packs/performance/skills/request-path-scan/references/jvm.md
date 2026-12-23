# request-path-scan on the JVM (Spring MVC, WebFlux, Quarkus)

MVC: a thread or virtual thread per request; JDBC and JPA may block there. WebFlux: an event loop; any JDBC call or `.block()` on it is a §4 finding (use R2DBC or a bounded elastic scheduler).

| § | Search for | Good shape |
|---|---|---|
| 2 | `.parallelStream()`, `CompletableFuture.supplyAsync(` over a list | a bounded executor, `StructuredTaskScope` |
| 4 | `.block()`, `.toFuture().get()` | stay reactive |
| 6 | `.readAllBytes()` | streaming with a cap |
| 7 | `new RestTemplate(`, `WebClient.create(`, `HttpClient.newHttpClient(` in a method | one bean |
| 8 | `Pattern.compile(`, `new ObjectMapper(` in a method | a static or a bean |
| 9 | `log.debug("x" + `, `String.format(` in a log call | `{}` arguments |
| 10 | `synchronized` around I/O. Before JDK 24 it also pins a virtual thread | copy, then call |
| 12 | `HttpRequest.newBuilder(` with no `.timeout`, `new RestTemplate()` | connect and read timeouts, a `TimeLimiter` |
| 14 | `Executors.newFixedThreadPool(`, `new LinkedBlockingQueue<>()` (no bound) | `ThreadPoolExecutor` with a bound and a rejection policy |
| 16 to 18 | in-memory sessions, `Bucket4j`, `RateLimiter.create(` | Spring Session on Redis or JDBC; Bucket4j proxy manager |
| 19 | `.transferTo(`, `Files.write(` | object storage |
| 20 | `@Scheduled(`, `RAMJobStore`, `scheduleAtFixedRate(` | ShedLock, Quartz JDBC clustered |
| 21 | `enableSimpleBroker(` | a STOMP broker relay |
| 22 | `@Async`, `CompletableFuture.runAsync(` for work that must happen | a queue or outbox |
| 23, 24 | listener `concurrency`, `prefetch`, `max.poll.interval.ms`, `DeadLetterPublishingRecoverer` | poll interval above the longest run; dedupe |

Proof: BlockHound for the loop, JMH `-prof gc` for §8, `asprof -e lock` for §10.
