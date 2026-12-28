# test-double-scan: Go

- Checked: mocks generated from the interface (mockery v3.8.0, uber-go/mock v0.6.0). Unchecked: testify `mock.Anything`, `.Maybe()`; gomock `.AnyTimes()`.
- Real engine: testcontainers-go v0.44.0. HTTP: `httptest` handlers built from the schema types.
