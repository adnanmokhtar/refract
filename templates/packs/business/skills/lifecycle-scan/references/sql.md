# SQL (any file, and DDL inside migration code)

- **Declaration:** `create type x_status as enum`, `check (status in (…))`, `default '…'`
- **Writes the script reads:** `update <t> set status = '<s>' [where status …]`, case-insensitive, multi-line
