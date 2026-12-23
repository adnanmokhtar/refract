# TypeScript: NestJS with MikroORM / Prisma / TypeORM / Drizzle / Sequelize / Knex; raw SQL in template strings

- **Money type and default rounding:** integer minor units in `number`/`bigint`; decimal.js / big.js half-up; dinero.js 2 (integer + scale, `allocate`); `numeric` read as a string by node-postgres, MikroORM `decimal`, TypeORM and Sequelize (correct: the conversion site is code-quality's)
- **Proration / anchor primitive (safe):** date-fns `addMonths`, Luxon `plus({ months })`, Day.js `add(1,'month')` clamp the day
- **Snapshot shape (safe):** `unit_price`, `currency`, `tax_rate`, `discount_alloc` columns on the order line entity
