# dead-code-scan: Python

Checked in October 2026.

- **§1:** vulture 2.16: `vulture <pkg> whitelist.py --min-confidence 80` (`--make-whitelist` records the reviewed false positives)
- **§3:** Ruff `F401` / `F811` / `F841`; `mypy --warn-unreachable`
- **Traps:** Framework hooks, pytest fixtures, `__getattr__`, pydantic validators and Celery tasks by name are invisible to vulture
