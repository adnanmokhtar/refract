# suite-execution-scan: Python (pytest 9)

- List: `pytest --collect-only -q`, with `-W error::pytest.PytestCollectionWarning`. Guard: `-o xfail_strict=true`.
- Mask: `-p no:warnings`, `PYTHONOPTIMIZE`. Retry: `--reruns`, `@pytest.mark.flaky`; no flaky gate.
