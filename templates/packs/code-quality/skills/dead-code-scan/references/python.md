# Tools that find unused and unreachable code: Python

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** vulture 2.16: `vulture <pkg> whitelist.py --min-confidence 80` (`--make-whitelist` records the reviewed false positives)
- **§3 unreachable / constant condition:** Ruff `F401` / `F811` / `F841`; `mypy --warn-unreachable`
- **Traps:** Framework hooks, pytest fixtures, `__getattr__`, pydantic validators and Celery tasks by name are invisible to vulture
