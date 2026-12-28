# Rails: writes that slip past a guard in the code

- `update_all`, `delete_all`, `insert_all` and `update_column(s)` skip validations and callbacks; `readonly?` does not stop `update_all` or `delete_all`.
- A trigger shows only in `structure.sql`, never in `schema.rb`.
