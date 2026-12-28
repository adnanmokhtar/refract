# test-double-scan: Java and Kotlin

- Checked: `MockitoExtension` (strict stubs by default). Unchecked: `RETURNS_DEEP_STUBS`, `lenient()`, mockk `relaxed = true`; a `@Spy @InjectMocks` on the code under test.
- Real engine: testcontainers-java 2.0.5. A `@DataJpaTest` needs a `flush()` before it asserts, or no constraint ran.
- HTTP: Spring Cloud Contract 5.0.3 stubs.
