# Node: what the validator lets through

**Nest pipe with class-validator** (measured on 12.1, 0.15). Ask each request type and each handler parameter:
- Is the type a class? The pipe skips `String`, `Boolean`, `Number`, `Array`, `Object`, `Buffer`, `Date`. An interface, alias, union or `X | null` (with `strictNullChecks`) becomes `Object`: nothing is checked, and the pipe turns `forbidUnknownValues` off, so nothing complains.
- One value read by name (`@Body('x')`, `@Query('x')`) as a string, number or array: no rule runs, and it can arrive as an array or object.
- Nested object: it needs both `@ValidateNested` and `@Type`. Either one alone leaves it unchecked.
- Array: `@IsArray` checks no item. Items need `{ each: true }`; objects need `@ValidateNested` and `@Type`.
- `groups` passed to the pipe: every rule with no group is skipped, unless it says `always: true`.
- `@IsOptional` skips `null` and `undefined`; `ValidateIf(v !== undefined)` refuses `null`.
- `@IsEnum` on a numeric enum accepts the key name as text.
- `whitelist` strips, `forbidNonWhitelisted` refuses; neither set keeps every unknown key.
- Where does the app-wide pipe not reach? A microservice needs `inheritAppConfig: true`, a gateway `@UsePipes`, a custom decorator `validateCustomDecorators: true`, `@Body({ schema })` in 12 `StandardSchemaValidationPipe`.

| Validator | `"false"` → boolean | `""` → number | `null` → number | `"12"` → int | unknown key |
|---|---|---|---|---|---|
| Nest pipe | 400 | 400 | skipped if optional | 400 | kept unless `whitelist` |
| with `enableImplicitConversion` | true | 0 | | 12 | same |
| zod 4 `z.coerce` | true (`"0"` too) | 0 | 0; date is the epoch | 12 | stripped; `strictObject` refuses |
| zod 4 `stringbool` | false | | | | |
| Fastify 5 ajv defaults | false | 400 | 0 or false | 12; 1.5 is 400 | removed when `additionalProperties: false`, else kept |
| joi 18 | false | refused | | accepted | refused |

zod `.optional()` refuses `null`. valibot strips; yup keeps.
**Settings.** `!!process.env.X`, `Boolean(process.env.X)` and Nest `config.get<boolean>()` are true for `"false"`; `Number("")` is 0; `parseInt("10ms")` is 10. A setting read once at boot that can never be empty is fine.

Tools, when the project already has them: `@darraghor/eslint-plugin-nestjs-typed` (§2, §6); Schemathesis `negative_data_rejection` on a local app. Install nothing. `dto-types.py --self-test` checks the type reader.
