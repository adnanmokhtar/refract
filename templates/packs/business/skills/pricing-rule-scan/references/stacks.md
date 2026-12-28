# pricing-rule-scan: default rounding and month arithmetic, billing platforms

## TypeScript

- decimal.js and big.js round half up; dinero.js 2 keeps integer + scale and splits with `allocate`. One `Decimal.set({ rounding })` changes the whole process.
- `numeric` arrives as a string from node-postgres, MikroORM, TypeORM and Sequelize: right, not a fault.
- date-fns `addMonths`, Luxon `plus({ months })` and Day.js `add(1, 'month')` clamp the day; `Date.setMonth` overflows (31 Jan → 3 Mar).

## Python

- `quantize` with no `rounding=` takes the context, half-even.
- `relativedelta(months=1)` clamps; `date.replace(month=…)` raises on day 31.

## Ruby

- `money` 7 rounds half up, 6 half-even: an upgrade moves the ties.
- `+ 1.month` and `advance(months:)` clamp the day.

## PHP

- A `decimal:2` cast is read as a string. brick/money demands an explicit `RoundingMode`.
- Carbon `addMonth` overflows (31 Jan → 3 Mar); `addMonthNoOverflow` clamps.

## Java and Kotlin

- `setScale(n)` with one argument throws when it would have to round. Moneta: `Monetary.getDefaultRounding()`.
- `plusMonths` clamps the day.

## Go

- shopspring `Round` is half away from zero, `RoundBank` half-even; govalues is half-even.
- `time.AddDate(0, 1, 0)` turns 31 Jan into 3 Mar.

## .NET

- `Math.Round` without `MidpointRounding` is half-even, and so is NodaMoney.
- `AddMonths` clamps the day.

## Billing platforms: Stripe, Chargebee, Recurly, Paddle

- Stripe amounts are integers in the currency's smallest unit: `500` is ¥500 but $5.00.
- `proration_behavior` and `billing_cycle_anchor_config.day_of_month` (clamps short months) are the platform's own; Stripe test clocks prove them.
- Safe snapshot: the Price id on the subscription item.
