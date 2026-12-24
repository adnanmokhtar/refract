# Retry and deadline library defaults

Rows of [`broker-semantics.md`](../broker-semantics.md): how to cite one and what the tags mean is there.

## Retry and deadline libraries

- **RY1** tenacity: Bare `@retry`: stop never, wait none, any exception: "retry forever without waiting".
- **RY2** p-retry: `retries` 10 · `factor` 2 · `minTimeout` 1 s · `maxTimeout` ∞ · **`randomize` false** (no jitter) · `maxRetryTime` ∞.
- **RY3** axios-retry: `retries` 3 · **`retryDelay` 0** · condition `isNetworkOrIdempotentRequestError`: idempotent methods on 5xx or network errors, **and any method, POST included, on a network error** · `shouldResetTimeout` false.
- **RY4** got: `limit` 2 · methods GET, PUT, HEAD, DELETE, OPTIONS, TRACE, QUERY (**not POST**) · status 408, 413, 429, 5xx · `backoffLimit` ∞ · `noise` ±100 ms.
- **RY5** go-retryablehttp: `RetryMax` 4 · wait 1–30 s · `DefaultBackoff` exponential **without jitter** · `DefaultRetryPolicy` retries transport errors, 429 and 5xx ≠ 501 **without checking the method (POST retried)**; `LinearJitterBackoff` is the jittered option.
- **RY6** Polly v8: `RetryStrategyOptions`: `MaxRetryAttempts` 3 · `Delay` 2 s · `BackoffType` **Constant** · **`UseJitter` false** · `ShouldHandle` = every exception except `OperationCanceledException`.
- **RY7** .NET standard handler: `AddStandardResilienceHandler`: rate limiter → total 30 s → retry 3, exponential, **jitter on**, 2 s → breaker → attempt 10 s; handles ≥ 500, 408, 429; **retries every HTTP method, POST included** unless `DisableForUnsafeHttpMethods()`; the docs say add **one** handler. `ConfigureHttpClientDefaults(…AddStandardResilienceHandler())` applies it to every client.
- **RY8** Resilience4j: Retry `maxAttempts` 3 (first call included) · `waitDuration` 500 ms **constant** · every exception.
- **RY9** Spring Framework 7 `@Retryable`: Core `@Retryable` / `RetryTemplate` (`@EnableResilientMethods`, Nov 2025): `maxRetries` 3 (4 invocations) · `delay` 1 s · any exception; jitter and multiplier opt-in. A second retry layer over Spring Retry, Resilience4j or a Kafka error handler is the nested shape.
- **RY10** AWS SDKs: Standard mode is the default (legacy still in the Java, Python, Ruby, PHP and C++ SDKs and the CLI): `max_attempts` **3** (DynamoDB 4), full jitter `random(0,1) × min(20 s, base × 2^n)`, base 50 ms (transient) or 1 000 ms (throttling), a quota of 500 retry tokens. **2026: new behaviour is opt-in through `AWS_NEW_RETRIES_2026=true`**, so read the SDK version **and** the environment. An SDK call inside another retry loop is nested retry; `maxAttempts: 1` plus one outer layer is the clean form. `[K?]`: per-SDK minimum versions and the default-flip date.
- **RY11** gRPC deadlines: No deadline by default ("effectively forever"); propagation automatic in Java and Go, explicit in C++; Node and Python: treat as manual. The deadline travels as a remaining timeout.
- **RY12** cenkalti/backoff v5: `InitialInterval` 500 ms · `RandomizationFactor` 0.5 (jittered) · `Multiplier` 1.5 · `MaxInterval` 60 s. `[K?]`: v5's elapsed and try caps.
