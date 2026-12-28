# assertion-strength-scan: Python (pytest 9)

- **Lint:** Ruff 0.16: `PT011`, `PT012`, `PT015`, `PT017`, `PT018`, `B011`, `B015`, `B017`, `B018`, `F631`, `PGH005`, `RUF006`
- **Strict switch:** `-W error::pytest.PytestUnraisableExceptionWarning` catches `assert coro()`; `PYTHONOPTIMIZE=1` shows helpers built on `assert`
