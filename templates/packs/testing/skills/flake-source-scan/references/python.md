# flake-source-scan: Python (pytest 9)

- Clock: freezegun 1.5.5, time-machine 3.5.1.
- Order: pytest-randomly 5.0.0 `--randomly-seed=N`; the polluter: `detect-test-pollution --failing-test <id> --tests tests/`.
- Network: pytest-socket 0.8.1 `--disable-socket --allow-hosts=127.0.0.1,::1`.
- Leaks: `python -X dev -W error::ResourceWarning -m pytest`. Repeat: pytest-repeat `--count=N -x -p no:randomly`.
