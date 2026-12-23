# coverage-gap: Ruby

## Ruby

- **Producer: every source file, branches on:** SimpleCov `enable_coverage :branch` + a Cobertura or LCOV formatter; `undercover --compare origin/main`
- **Report:** Cobertura / LCOV
- **Trap:** no branch data unless enabled
