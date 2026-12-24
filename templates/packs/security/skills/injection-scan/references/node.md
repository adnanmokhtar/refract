# injection-scan: Node and TypeScript

**Splices (a finding) / binds (safe)**
| Library | Splices | Binds |
|---|---|---|
| Prisma | `$queryRawUnsafe`, `$executeRawUnsafe`, `$queryRaw(Prisma.raw(x))` | `` $queryRaw`… ${x}` `` (tagged) |
| Drizzle, postgres.js, Slonik | `sql.raw(x)`, `sql.unsafe(x)` | `` sql`… ${x}` `` |
| knex, Sequelize | `knex.raw('a = ' + x)`, `*Raw(...)`, `Sequelize.literal(x)` | `knex.raw('a = ?', [x])`, `query(q, { replacements })` |
| TypeORM | `query()` and builder `` .where(`${x}`) ``, `orderBy(string)` (placed as written) | `:named` parameters |
| MikroORM | `` em.execute(`… ${x}`) ``, `` raw(`… ${x}`) ``, `qb.where('a = ' + x)`, a `{ [raw(x)]: v }` key | `em.execute(q, [x])`, `raw('a = ?', [x])`, `` sql`…${x}` ``, `raw(alias => …)` using only the alias |

- **Identifiers.** Allow-list map, `dir === 'asc' ? 'ASC' : 'DESC'`, `Math.min(Number.parseInt(limit, 10) || 20, 100)`. Before rating `orderBy({ [field]: dir })` read the ORM's builder in `node_modules`: MikroORM 6.6 quotes the key and checks the direction, so the risk there is sorting by a hidden column. An optional sort allow-list is hardening until a caller passes request input.
- **NoSQL and operator objects.** `User.findOne({ email: req.body.email })`, `find(req.body)`, `$where`. MikroORM `{ $ne }`, Prisma `{ not: '' }`, Sequelize string operators. NestJS `ValidationPipe` skips a primitive parameter, so `@Body('x') x: string` can be an object; `@Allow()` and a bare `@IsObject()` survive `whitelist: true`. Express 4 with `qs` builds `{ $ne }` from `?a[$ne]=`; Fastify's parser is flat. Mongoose: `sanitizeFilter`.
- **Process.** `exec`, `execSync`, `spawn(x, args, { shell: true })` → `execFile('/usr/bin/convert', [file, out])`.
- **Eval.** `eval`, `new Function`, `setTimeout(string)`, `require(input)`. `vm` and `vm2` are not sandboxes. → a handler map, JSON Logic.
- **Templates.** `Handlebars.compile`, `ejs.render`, `pug`, `nunjucks`, `_.template` on input. `res.render('x', req.query)` lets EJS options in: pick the fields. 7c fix: `tpl.replace(/\{\{(\w+)\}\}/g, (_, k) => VARS[k] ?? '')`; a plain string replacement expands `$&` and `` $` ``.
- **XML.** `libxmljs` with `noent: true` is XXE. `xml2js` and `fast-xml-parser` are not: check their entity limits.
- **LDAP.** `new EqualityFilter({ attribute, value })`.
- **Headers and logs.** Node's `http` rejects CR/LF. pino, winston `json` escape newlines; check whether `pino-pretty` ships to production.
- **Deserializers.** `node-serialize`, `serialize-to-js`, `funcster` → `JSON.parse` plus a schema.
- **Prototype pollution.** `_.merge`, `_.set(o, path, v)`, `o[a][b] = v`, a hand-written merge. Fastify and Nest on Fastify reject `__proto__` and `constructor.prototype` in JSON; Express and bare `JSON.parse` keep them. Doors left on Fastify: multipart field maps, urlencoded, `JSON.parse(rawBody)`. `Object.assign` with a parsed `__proto__` changes only that copy: medium. Fix: skip the three keys, `Object.create(null)`, a `Map`, or a strict schema.
- **ReDoS.** One slow match stalls every user. `str.match(x)` compiles a string. Polynomial shapes are real: one 50,000-character input took over 2 s. 13c needs `recheck@4` installed by the user; without it the lines are a reading list and the class is `partial`.
