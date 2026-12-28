# TypeScript

- decimal.js and big.js round half up; dinero.js 2 keeps integer + scale and splits with `allocate`. One `Decimal.set({ rounding })` changes the whole process.
- `numeric` arrives as a string from node-postgres, MikroORM, TypeORM and Sequelize: right, not a fault.
- date-fns `addMonths`, Luxon `plus({ months })` and Day.js `add(1, 'month')` clamp the day; `Date.setMonth` overflows (31 Jan → 3 Mar).
