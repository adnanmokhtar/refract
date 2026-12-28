# error-handling-scan: Python

Checked in October 2026: Ruff 0.16.10, pyright 1.1.414.

- **§1 to §3:** `S110`, `S112`, `E722`, `PLW0133`, `PLW1510` (`subprocess.run` without `check`)
- **§4:** `RUF006`, `ASYNC1xx`; pyright `reportUnusedCoroutine`
- **§5 to §6:** `BLE001`, `B904`, `B012`, `TRY201`, `TRY203`, `TRY400`
- **§7:** `SIM115`
- **Proof at run time:** `-W error::RuntimeWarning`, `-X dev -W error::ResourceWarning`
- `ruff check --select S110,S112,E722,BLE001,B904,B012,TRY,RUF006,ASYNC,PLW0133,PLW1510,SIM115 --output-format json .`
- `npx --no pyright --outputjson`
- `pytest -W error::RuntimeWarning` finds coroutines never awaited.
