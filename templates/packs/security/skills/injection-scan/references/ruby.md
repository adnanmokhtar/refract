# injection-scan: Ruby and Rails

- **SQL.** Splices: `where("a = #{v}")`, `order(params[:sort])`, `find_by_sql`, `Arel.sql`, `connection.execute`. Binds: `where(a: v)`, `where("a = ?", v)`.
- **Process.** Backticks, `%x`, `system("cmd #{x}")`, `IO.popen`, `Open3` with one string → `system(bin, *args)`.
- **Eval.** `eval`, `instance_eval`, `obj.send(params[:m])`, `params[:type].constantize` → a map.
- **Templates.** `ERB.new(params[:t])`, `render inline:`.
- **XML.** Nokogiri with `noent` or `dtdload`.
- **Deserializers.** `Marshal.load`, `YAML.unsafe_load`; `YAML.load` is safe only on Psych 4 or later (Ruby 3.1): check the lockfile → `YAML.safe_load(permitted_classes: [...])`.
- **NoSQL.** Nested params turn `a[$ne]=` into a hash.
