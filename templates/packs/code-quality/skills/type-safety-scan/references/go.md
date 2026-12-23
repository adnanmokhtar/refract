# Checker rules and commands that find type escapes: Go

Read the installed version and the enabled rules first; these were checked in October 2026: golangci-lint v2.14. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `forcetypeassert`
- **§2 non-null assertion:** nilaway (module plugin; candidate generator only)
- **§3 strictness:** no rule: the script's group and reading
- **§4 escape type on the surface:** by reading
- **Ratchet:** no rule: the script's group and reading
