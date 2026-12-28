# injection-scan: Ruby and Rails

- `order(params[:sort])`, `Arel.sql`, `where("a = #{v}")` splice. `Open3` and `system` with **one** string use a shell.
- `obj.send(params[:m])`, `params[:type].constantize`, `render inline:`.
- `YAML.load` is safe only on Psych 4 or later (Ruby 3.1): check the lockfile. Nokogiri is XXE only with `noent` or `dtdload`.
- Nested params turn `a[$ne]=` into a hash.
