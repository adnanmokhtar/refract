---
purpose: Mechanical halt for observability commands — span/metric/log/alert naming parity with sibling instrumentation.
---

# Mechanical halt — instrumentation-naming parity

Before finishing, search the repo's own instrumentation. Any failure = **HALT**, surface, do not advance:

1. **Span attributes:** each new name (`setAttribute` / `set_attribute` / SDK equivalent) matches sibling spans for the same meaning (`tenant_id`, `user_id`, `request_id`, `route`, …).
2. **Metric names:** the prefix root and separator of the closest sibling feature. A new prefix needs an ADR.
3. **Log fields:** each is reused from sibling logs or documented in an ADR.
4. **Alert severity:** the labels siblings use (`page` / `ticket` / `info`). A new tier needs an ADR.

In the output: `Naming-parity: ✓ | halts=<N>`.
