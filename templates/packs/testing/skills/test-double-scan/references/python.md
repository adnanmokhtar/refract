# test-double-scan: Python

- Checked: `create_autospec(X, spec_set=True)`, `MagicMock(spec=X)`. Unchecked: `MagicMock()` with no spec; `Mock(unsafe=True)`; `@patch` of the function then called.
- Real engine: testcontainers-python 4.15.0; `on_commit` in tests: pytest-django 4.14.0 `django_capture_on_commit_callbacks`.
- HTTP: `responses` or `respx` bodies validated against the schema.
