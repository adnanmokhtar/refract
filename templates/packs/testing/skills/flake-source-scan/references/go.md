# flake-source-scan: Go

## Go 1.25+

- **Freeze clock / zone:** an injected clock; `testing/synctest` for virtual time (its clock starts at 2000-01-01 UTC, so date boundaries still need an injected clock)
- **Seed and order:** `-shuffle=on` (within a package; prints the seed)
- **Network guard:** `httptest.NewServer`
- **Leak / race oracle:** `-race`; goleak v1.3.0 `VerifyTestMain`
- **Repeat:** `-count=N` (`-count=1` also bypasses the cache)
