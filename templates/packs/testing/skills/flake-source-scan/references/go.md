# flake-source-scan: Go 1.25+

- Clock: an injected one. `testing/synctest` gives virtual time, but it starts at 2000-01-01 UTC, so date boundaries still need the injected clock.
- Order: `-shuffle=on` (within a package; prints the seed). Leaks: `-race`; goleak v1.3.0 `VerifyTestMain`.
- Repeat: `-count=N`; `-count=1` also bypasses the cache.
