# PHP

- A `decimal:2` cast is read as a string. brick/money demands an explicit `RoundingMode`.
- Carbon `addMonth` overflows (31 Jan → 3 Mar); `addMonthNoOverflow` clamps.
