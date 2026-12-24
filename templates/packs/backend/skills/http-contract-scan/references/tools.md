# Tools, when the binary is here

- **oasdiff** (Go binary or the `tufin/oasdiff` image, pinned; npm has no real package): `oasdiff breaking <committed> <generated> --fail-on ERR`, with `<generated>` built from the code in the same run. Without `--fail-on ERR` it exits 0 on a breaking change: that run is NOT-RUN. Nothing committed: NOT-RUN (no baseline).
- **Schemathesis**: `st run <spec> --url <local or stated non-production base> --checks all --max-examples 50 --seed 1 --max-time 300`. Its stateful checks follow `links` on response objects only; 0 links covered is NOT-RUN for them.
- **Prism**: `prism proxy openapi.yaml http://localhost:3000 --errors` in front of the e2e suite. It sees only what the suite sends.
- **golangci-lint** with `bodyclose` enabled: §12 in a Go module.
- A spec linter's warning (Spectral, Redocly) is never a code finding.
