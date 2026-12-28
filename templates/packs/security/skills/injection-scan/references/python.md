# injection-scan: Python

- Django `.extra(...)`, `RawSQL`, `objects.raw(f"…")`, SQLAlchemy `text(f"…")`, `order_by(text(sort))` splice. An f-string **inside the params tuple** is a value.
- `psycopg.sql.Identifier` only with the allow-list.
- The hit may be the `shell=True` line: read up to the call.
- `SandboxedEnvironment` narrows the damage only.
- `lxml` with `resolve_entities=True` → `defusedxml`. `xml.etree` is not XXE: check entity expansion.
- **Deserializers beyond pickle.** `joblib`, `shelve`, `pd.read_pickle`, `jsonpickle.decode`, `torch.load` without `weights_only=True`, `numpy.load(allow_pickle=True)`.
- **Class pollution.** A recursive `setattr` merge that reaches `__class__.__init__.__globals__`.
- No linear regex engine in the standard library.
