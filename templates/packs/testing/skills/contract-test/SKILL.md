---
name: contract-test
description: Use when a frontend and a backend, or two services, are deployed apart and may disagree on the API, or before a breaking API change. Writes and verifies consumer-driven contracts (Pact and similar), checks recorded responses against the schema, and reads the deploy gate. Not for one service's own behaviour.
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# contract-test

One question: **do two services that deploy apart still agree on the wire?** The consumer says what it reads; the provider proves it sends that.

## Find what exists

`bash <this skill's base directory>/scripts/contract-test.sh <root>` (installed as `.claude/skills/contract-test/scripts/`). Group 0: contract tools, pact files, a broker or
`can-i-deploy` step in CI. Group 1: how many shipped files call an API. Group 2: each test file that answers for a provider (MSW, nock, WireMock, a recorded cassette),
`SCHEMA-CHECKED` or `UNCHECKED`. No Bash: Grep for those names.

`UNCHECKED` is a body written by hand: the provider can change and the test stays green. It is a candidate, unless the client under test parses every reply through a schema anyway (2b counts
those files): then hardening. A helper is matched by file name inside its own app, so read a `via`.

A single deployable needs no contract: its own integration tests cover it. A vendor you cannot ask to verify is a test double: pin its reply, check it against a schema,
watch for drift (`ai/patterns/test-doubles.md`).

## Write the contract, from the consumer

1. Take a real call site (`path:line`) and list the fields it reads. **Nothing else goes in the contract.** Never start from the provider's spec or from what the backend prefers.
2. Write one test per interaction with the tool the repo has (Pact in most languages, Spring Cloud Contract): given a state, this request, this answer.
3. Match loosely where the consumer does: a type matcher for a value it only shows, a pattern for one it parses, the exact value only where it branches on it. Pinning every
   field is a fault: it breaks on changes nobody would notice. `like(anything())` everywhere pins nothing.
4. Publish it to the broker with the consumer's version. An unpublished or unversioned contract protects nobody.

One stack's shape, to translate:

```ts
provider.addInteraction({
  state: 'user exists with id 42', uponReceiving: 'GET /users/42',
  withRequest: { method: 'GET', path: '/users/42' },
  willRespondWith: { status: 200, body: like({ id: 42, name: string(), email: email() }) },
});
await userApi.getUser(42);   // the real client, against the mock
```

## Verify it, on the provider

1. Fetch the contracts of the consumer versions in use: the verifier's consumer version selectors `mainBranch` and `deployedOrReleased`. To see which consumers exist, `pact-broker list-latest-pact-versions --broker-base-url "$PACT_BROKER_URL"` (every provider; read this one's rows).
2. Start the **real** provider, with a handler that sets up each `state` and cleans up after itself.
3. Replay every interaction and keep the machine-readable result (JS `verifier.verify()`, JVM `./gradlew pactVerify`, Go `pact-provider-verifier … --format=json`).
4. For each mismatch take the interaction, the field, status or header that differs, and the consumer's call site. A mismatch fails the build; it is never a warning.
5. Before a deploy: `pact-broker can-i-deploy --pacticipant <provider> --version <sha> --to-environment production`. Red stops the deploy.

## Stop when

- an interaction has no consumer call site;
- the contract was written from the provider's side;
- `can-i-deploy` is skipped, or a contract has no consumer version;
- you would write "contracts pass" with no replayed count.

## Output

```
Contract verification: <provider> @ <sha>  (broker=<url>)
Consumers verified: 2  |  Interactions replayed: 14  |  Passed: 13  |  Mismatched: 1
MISMATCHES (the build fails):
  <consumer-a> "GET /users/42 → 200 with user body"
    expected body.email (read as an email)  ←  provider returned null
    consumer call site: web/src/api/user.client.ts:31
can-i-deploy (to production): BLOCKED until the mismatch above is fixed.
```

## Not here

A contract checks the shape of a reply, never whether the number in it is right. That is the provider's own tests: `coverage-gap`, `mutation-probe`, `property-invariants`. Speed under load → `load-test`
(performance pack).
