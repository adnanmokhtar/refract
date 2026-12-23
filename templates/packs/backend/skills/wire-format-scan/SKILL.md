---
name: wire-format-scan
description: "Use when asked to audit, review or check the money, id, date or number fields an API or service sends and receives, or when a client saw a wrong amount, id, date or missing field. Finds values that change between the code and the response or queue. Read-only."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: wire-format-scan

Finds values that are right in the database and wrong in the bytes a client or a consumer gets. Nothing fails loudly; only the rendered text shows it.

## Run

1. **Find what renders each response**: serializer settings, response schemas, mappers, every hand-built mapper beside the shared one, and the process time zone.
2. With a shell: `bash <this skill's folder>/scripts/wire-format-scan.sh <server roots>` from the repository root. `WF0` is that setup, `WF<class>` are hits, count lines tell you which columns to read; a failed lane was not looked at. Without a shell, or for about 40 files or fewer: read every file whole.
3. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md). It says what the serializer, the driver and the ORM do by default.
4. **Follow each money, id and time field** from its column, through the type it is read into, to the response, the queue payload, the cache and the export; and from the request back in. Ask what digits, type, zone and precision come out, and what the contract says.

Report when you can write the stored value and the different value that comes out. A known default of the declared version is evidence. One link unread: print the row as unconfirmed with the value to seed.

## Classes

**§1 A decimal leaves as a float, or loses its scale.** `10.10` becomes `10.1`, `1000.00` becomes `1E+3`. Look at the coercion setting, a float serializer, a double field for money, `toNumber()` in a mapper. Safe: a decimal string; integer minor units with a currency; a documented number; a rate or a measure. Prove (V339): seed `10.10`, `0.10`, `1000.00` and compare the text. High; blocker when a client sends it back to a charge.

**§2 A 64-bit number breaks.** An id or amount above 2^53 loses a digit in a JavaScript client or an untyped decode; a `BigInt` makes the response a 500; a driver returns a string that code adds as text. Safe: ids as strings; one converter every read goes through, with a test that lists the columns; a write that refuses larger values. Prove (V339): seed 9007199254740993. High.

**§3 The serializer reshapes the answer.** A response schema cuts `12.7` to `12`, turns `null` into `""`, or drops a field the code added. Compare each schema type with the value the handler returns. Safe: a schema that hides internals on purpose. Prove (V338): the response equals the object, field by field. High when a value changes; medium when a field is lost.

**§4 Output rounds differently from the charge.** No rounding mode is named, so a tie goes another way than in the calculation or at the provider. Safe: the mode written and the same in both. Prove (V348): `x.xx5`, positive and negative. Medium; high when it is the charged amount.

**§5 Money as a float in a message.** `float(amount)` or `Number(amount)` inside a queue, event, cache or outbound call; a double in an event schema. Prove (V348): send 19.99 and read the raw payload. High.

**§6 A time is read wrongly.** The field accepts a time with no zone, so the server's zone decides the instant; an impossible date rolls over; a calendar day is held as an instant and shifts. Safe: a type that needs an offset; a strict string; opening hours and birthdays as local values. Prove (V347): the same body under two server zones. High for an instant; medium for a day.

**§7 The offset or precision is lost on the way out.** `+03:00` rewritten to `Z` against the contract; dates as arrays or epochs from a second mapper; microseconds cut from a cursor, which skips rows; two zone settings that disagree. Safe: documented UTC. Prove (V349): a round trip of `10:00:00.123456+03:00`. Medium; high on a cursor.

**§8 No way to set the clock in a test.** Never a finding: name it as what blocks a proof above.

## Another skill's class

Sums, minor units, the rounding point and clock calls in plain code are code-quality's; column types are database's; a secret field returned is security's; event versions are distributed-systems'; request number coercion is `validation-boundary-scan` §4; a schedule's zone is `job-lifecycle-scan` §6; cursor order is `http-contract-scan` §7. One line naming the owner; if its pack is not installed, report it here as an ordinary finding.

## Output

```
wire-format-scan: <serializer, ORM, driver versions> · setup <file:line | none> · process zone <…> · script | read by hand
<file:line>  <severity>  §<n>  <stored value> → <what is sent>; contract <…>. Fix: <the project's mapper, money type or date helper>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the value to seed>
§1 checked (<fields read> → <findings>) · … · §8 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all eight. One wrong setting is one finding with its fields counted. Check the text of the response, not the object the handler returned. Never hide a row instead of fixing it: rounding in the test, a tolerance on money, a schema widened to `number`, a zone set only in the test.
