---
name: wire-format-scan
description: "Checks money, id, date and number fields an API or service sends and receives: values right in the database and wrong in the bytes a client or consumer gets. Read-only. Not for the arithmetic itself (correctness-smell-scan)."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: wire-format-scan

Values right in the database and wrong in the bytes a client or a consumer gets. Nothing fails loudly; only the rendered text shows it.

## Run

1. **Find what renders each response**: serializer settings, response schemas, every hand-built mapper beside the shared one, and the process time zone.
2. About 40 files or fewer, or no shell: read every file whole. Larger: `bash <this skill's folder>/scripts/wire-format-scan.sh <server roots>` from the repository root. `WF0` is that setup, `WF<class>` are hits, count lines tell you which columns to read; a failed lane was not looked at.
3. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md): what the serializer, the driver and the ORM do by default.
4. **Follow each money, id and time field** from its column, through the type it is read into, to the response, the queue payload, the cache and the export; and from the request back in. What digits, type, zone and precision come out, and what does the contract say?

Report when you can write the stored value and the different value that comes out. A known default of the declared version is evidence. One link unread: unconfirmed, with the value to seed.

## Classes

The V-number is the proof ([`proof-oracles.md`](../../../../snippets/proof-oracles.md)).

**§1 A decimal leaves as a float, or loses its scale.** `10.10` becomes `10.1`, `1000.00` becomes `1E+3`: a coercion setting, a float serializer, a double field, `toNumber()` in a mapper. Safe: a decimal string; integer minor units with a currency; a rate or a measure. V339. High; blocker when a client sends it back to a charge.

**§2 A 64-bit number breaks.** An id or amount above 2^53 loses a digit in a JavaScript client or an untyped decode; a `BigInt` makes the response a 500; a driver returns a string that code adds as text. Safe: ids as strings; one converter every read goes through, with a test that lists the columns. V339. High.

**§3 The serializer reshapes the answer.** A response schema cuts `12.7` to `12`, turns `null` into `""`, or drops a field the code added. Compare each schema type with the value the handler returns. Safe: a schema that hides internals on purpose. V338. High when a value changes; medium when a field is lost.

**§4 Output rounds differently from the charge.** No rounding mode is named, so a tie goes another way than in the calculation or at the provider. V348. Medium; high when it is the charged amount.

**§5 Money as a float in a message**: queue, event, cache, outbound call, a double in an event schema. V348. High.

**§6 A time is read wrongly.** A time with no zone is accepted, so the server's zone decides the instant; an impossible date rolls over; a calendar day is held as an instant and shifts. Safe: a type that needs an offset; opening hours and birthdays as local values. V347. High for an instant; medium for a day.

**§7 The offset or precision is lost on the way out.** `+03:00` rewritten to `Z` against the contract; dates as arrays or epochs from a second mapper; microseconds cut from a cursor, which skips rows; two zone settings that disagree. Safe: documented UTC. V349. Medium; high on a cursor.

**§8 No way to set the clock in a test.** Never a finding: name it as what blocks a proof above.

## Another skill's class

Sums, minor units, the rounding point and clock calls in plain code are code-quality's; column types are database's; a secret field returned is security's; event versions are distributed-systems'; request number coercion is `validation-boundary-scan` §4; a schedule's zone is `job-lifecycle-scan` §6; cursor order is `http-contract-scan` §7. One line naming the owner; pack not installed: report it here.

## Output

```
wire-format-scan: <serializer, ORM, driver versions> · setup <file:line | none> · process zone <…> · script | read by hand
<file:line>  <severity>  §<n>  <stored value> → <what is sent>; contract <…>. Fix: <the project's mapper, money type or date helper>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the value to seed>
§1 checked (<fields read> → <findings>) · … · §8 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all eight. One wrong setting is one finding with its fields counted. Check the text of the response, not the object the handler returned. Never hide a row instead of fixing it: rounding in the test, a tolerance on money, a schema widened to `number`, a zone set only in the test.
