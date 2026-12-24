# test-double-scan: Java and Kotlin

## JVM

- **Checked double:** Mockito with `MockitoExtension` (strict stubs by default)
- **Unchecked shape:** `RETURNS_DEEP_STUBS`, `lenient()`, mockk `relaxed = true`; a `@Spy @InjectMocks` SUT
- **Real engine / real dependency:** testcontainers-java 2.0.5; a `flush()` before asserting in `@DataJpaTest`
- **Schema-checked HTTP mock:** Spring Cloud Contract 5.0.3 stubs
