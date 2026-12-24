# injection-scan: Python

- **SQL.** Splices: `cursor.execute(f"…{x}")`, `execute("…%s" % x)`, Django `objects.raw(f"…")`, `.extra(...)`, `RawSQL`, SQLAlchemy `text(f"…")`, `order_by(text(sort))`. Binds: `execute(sql, params)`, `raw(sql, [v])`, `text(":x")` with params. An f-string inside the params tuple is a value.
- **Identifiers.** Map to constants; `psycopg.sql.Identifier` only with the allow-list.
- **NoSQL.** `db.users.find(request.get_json())`.
- **Process.** `subprocess.run(cmd, shell=True)`, `os.system`, `os.popen` → `subprocess.run(["/usr/bin/ping", "-c", "1", "--", host])`. The hit may be the `shell=True` line: read up to the call.
- **Eval.** `eval`, `exec`, `getattr(handlers, input)()`, `importlib.import_module(input)` → a map; `ast.literal_eval` for literals.
- **Templates.** `render_template_string(... + x)`, `jinja2.Template(user)` → `render_template("x.html", name=x)`. `SandboxedEnvironment` narrows the damage only.
- **XML.** `lxml` with `resolve_entities=True` → `defusedxml`. `xml.etree` is not XXE: check entity expansion.
- **LDAP, XPath.** `ldap.filter.escape_filter_chars(user)`; `tree.xpath("//user[name=$n]", n=n)`.
- **Deserializers.** `pickle`, `dill`, `joblib`, `shelve`, `pd.read_pickle`, `jsonpickle.decode`, `marshal`, `yaml.load` with a full or unsafe loader, `torch.load` without `weights_only=True`, `numpy.load(allow_pickle=True)` → JSON with a schema, `yaml.safe_load`, safetensors.
- **Class pollution.** A recursive `setattr` merge that reaches `__class__.__init__.__globals__`.
- **ReDoS.** `re.compile(input)` → `re.escape`; no linear engine in the standard library.
