# flake-source-scan: Python

## pytest 9

- **Freeze clock / zone:** freezegun 1.5.5 `@freeze_time`, time-machine 3.5.1
- **Seed and order:** pytest-randomly 5.0.0 `--randomly-seed=N`; `detect-test-pollution --failing-test <id> --tests tests/`
- **Network guard:** pytest-socket 0.8.1 `--disable-socket --allow-hosts=127.0.0.1,::1`
- **Leak / race oracle:** `python -X dev -W error::ResourceWarning -m pytest`; pytest-timeout
- **Repeat:** pytest-repeat `--count=N -x -p no:randomly`
