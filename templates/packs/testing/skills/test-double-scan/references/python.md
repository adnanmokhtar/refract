# test-double-scan: Python

## Python

- **Checked double:** `create_autospec(X, spec_set=True)`, `MagicMock(spec=X)`
- **Unchecked shape:** `MagicMock()` / `Mock()` with no spec; `Mock(unsafe=True)`; `@patch` of the function then called
- **Real engine / real dependency:** testcontainers-python 4.15.0; pytest-django 4.14.0 `django_capture_on_commit_callbacks`
- **Schema-checked HTTP mock:** responses / respx bodies validated against the schema
