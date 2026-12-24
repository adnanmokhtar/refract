# Rules and commands that find hidden errors: Python

Read the installed version and the enabled rules first; these were checked in October 2026: Ruff 0.16.10, pyright 1.1.414. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** `S110`, `S112`, `E722`, `PLW0133`, `PLW1510` (`subprocess.run` without `check`)
- **§4 async:** `RUF006`, `ASYNC1xx`; pyright `reportUnusedCoroutine`
- **§5 to §6 catch-all, cause, finally:** `BLE001`, `B904`, `B012`, `TRY201`, `TRY203`, `TRY400`
- **§7 paired state:** `SIM115`
- **Runtime hook (proof):** `-W error::RuntimeWarning`, `-X dev -W error::ResourceWarning`

- `ruff check --select S110,S112,E722,BLE001,B904,B012,TRY,RUF006,ASYNC,PLW0133,PLW1510,SIM115 --output-format json .`
- `npx --no pyright --outputjson`
- `pytest -W error::RuntimeWarning` finds coroutines never awaited.
