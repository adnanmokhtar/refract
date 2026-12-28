# injection-scan: Node and TypeScript

| Library | Splices | Binds |
|---|---|---|
| Prisma | `$queryRawUnsafe`, `$queryRaw(Prisma.raw(x))` | `` $queryRaw`… ${x}` `` (tagged) |
| Drizzle, postgres.js, Slonik | `sql.raw(x)`, `sql.unsafe(x)` | `` sql`… ${x}` `` |
| knex, Sequelize | `knex.raw('a = ' + x)`, `Sequelize.literal(x)` | `knex.raw('a = ?', [x])`, `query(q, { replacements })` |
| TypeORM | `` .where(`${x}`) ``, `orderBy(string)` (placed as written) | `:named` parameters |
| MikroORM | `` em.execute(`… ${x}`) ``, `` raw(`… ${x}`) ``, a `{ [raw(x)]: v }` key | `em.execute(q, [x])`, `raw('a = ?', [x])`, `` sql`…${x}` ``, `raw(alias => …)` using only the alias |

- **Identifiers.** Before rating `orderBy({ [field]: dir })` read the ORM's builder in `node_modules`: MikroORM 6.6 quotes the key and checks the direction, so the risk there is sorting by a hidden column.
- **Operator objects.** MikroORM `{ $ne }`, Prisma `{ not: '' }`, Sequelize string operators. NestJS `ValidationPipe` skips a primitive parameter, so `@Body('x') x: string` can be an object; `@Allow()` and a bare `@IsObject()` survive `whitelist: true`. Express 4 with `qs` builds `{ $ne }` from `?a[$ne]=`; Fastify's parser is flat.
- `vm` and `vm2` are not sandboxes. `res.render('x', req.query)` lets EJS options in.
- 7c fix: `tpl.replace(/\{\{(\w+)\}\}/g, (_, k) => VARS[k] ?? '')`; a plain string replacement expands `$&` and `` $` ``.
- **XML.** `libxmljs` with `noent: true` is XXE. `xml2js` and `fast-xml-parser` are not: check their entity limits.
- **Logs.** Check whether `pino-pretty` ships to production.
- **Prototype pollution.** Fastify and Nest on Fastify reject `__proto__` and `constructor.prototype` in JSON; Express and bare `JSON.parse` keep them. Doors left on Fastify: multipart field maps, urlencoded, `JSON.parse(rawBody)`. `Object.assign` with a parsed `__proto__` changes only that copy: medium.
- **ReDoS.** `str.match(x)` compiles a string. Polynomial shapes are real: one 50,000-character input took over 2 s. 13c needs `recheck@4` installed by the user; without it the lines are a reading list and the class is `partial`.
