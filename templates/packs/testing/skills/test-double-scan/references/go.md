# test-double-scan: Go

## Go

- **Checked double:** mockery v3.8.0 or uber-go/mock v0.6.0 mocks generated from the interface
- **Unchecked shape:** testify `mock.Anything`, `.Maybe()`; gomock `.AnyTimes()`
- **Real engine / real dependency:** testcontainers-go v0.44.0
- **Schema-checked HTTP mock:** `httptest` handlers built from the schema types
