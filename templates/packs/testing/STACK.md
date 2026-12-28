# Testing pack: stack assumption

The pages need a test runner with a fake clock and doubles, and use, where the project has them, a real database for integration tests, a property-based tool, a coverage report, a mutation tool, and test lint rules at error in CI.

## Substitution table

Examples are TypeScript with a Jest-like runner. Substitute:

| Vitest / Jest + TS (illustrated) | pytest (Python) | JUnit / Spring (Java) | Go testing | RSpec (Ruby) | Substitution source |
|---|---|---|---|---|---|
| `describe` / `it` | `class TestX:` / `def test_x` | `@Test` methods | `func TestX(t *testing.T)` | `describe` / `it` | suite + case |
| `expect(x).toBe(y)` | `assert x == y` | `assertEquals(y, x)` | `if x != y { t.Fatalf(...) }` | `expect(x).to eq(y)` | assertion |
| `vi.useFakeTimers({ now: ... })` | `freezegun.freeze_time(...)` | `Clock.fixed(...)` | `clockwork` / DI clock | `Timecop.freeze` | fake clock |
| `vi.fn()` / `jest.fn()` | `MagicMock()` / `monkeypatch` | `Mockito.mock(...)` | gomock / testify mock | `instance_double` | mock primitive |
| `msw` / `nock` | `responses` / `httpx_mock` | WireMock | `httptest.NewServer` | `WebMock` | HTTP-call faking |
| `fast-check` `fc.property` | `hypothesis @given` | jqwik | `pgregory.net/rapid` | `rantly` | property-based tests |
| Testcontainers (Node) | testcontainers-python | Testcontainers (JVM) | `dockertest` | testcontainers-ruby | real-DB integration |
| StrykerJS | mutmut | PIT | gremlins / go-mutesting | mutant | mutation testing |

PHP has PHPUnit mocks and Mockery; .NET Moq and NSubstitute; Rust mockall and wiremock; Elixir Mox.

Each detector keeps its facts per runner in `references/<stack>.md`. Check a version against the lockfile, never from memory.

**Two traps:**

- A lint plugin's `recommended` set can leave the rules that matter at warn (`eslint-plugin-jest`, `eslint-plugin-mocha`). It guards nothing until CI runs it on the test files at error, or with `--max-warnings 0` ([`precedents/testing.md`](../../snippets/precedents/testing.md) § 9).
- The runner may already refuse a focus: Vitest's `allowOnly` is off in CI by default. Jest has no such key (use `no-focused-tests`), Mocha has `--forbid-only`, Playwright `forbidOnly`. pytest has none.

The project's own names: `_extracted-idioms.md` and `_extracted-codebase.md § Testing`.
