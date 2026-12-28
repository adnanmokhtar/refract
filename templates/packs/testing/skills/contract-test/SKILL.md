---
name: contract-test
description: "Writes and verifies consumer-driven contracts (Pact and alike), checks recorded replies against the schema, and reads the deploy gate. For a frontend and backend, or two services deployed apart, or before a breaking API change. Not one service alone."
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# contract-test

Do two services that deploy apart still agree on the wire? The consumer says what it reads; the provider proves it sends that. It checks the shape of a reply, never whether the number in it is right.

## Find what exists

`bash <this skill's base directory>/scripts/contract-test.sh <root>`. Group 0: contract tools, pact files, a broker or `can-i-deploy` step in CI. Group 1: how many shipped files call an API. Group 2: each test file that answers for a provider (MSW, nock, WireMock, a cassette), `SCHEMA-CHECKED` or `UNCHECKED`. A helper is matched by file name inside its own app, so read a `via`.

`UNCHECKED` is a body written by hand: the provider can change and the test stays green. It is a candidate, unless the client under test parses every reply through a schema anyway (2b counts those files): then hardening.

A single deployable needs no contract. A vendor you cannot ask to verify is a test double: pin its reply, check it against a schema, watch for drift.

## Write the contract, from the consumer

1. Take a real call site (`path:line`) and list the fields it reads. **Nothing else goes in the contract.** Never start from the provider's spec.
2. One test per interaction, with the tool the repo has: given a state, this request, this answer. It drives the real client against the mock.
3. Match as loosely as the consumer does: a type matcher for a value it only shows, a pattern for one it parses, the exact value only where it branches on it. Pinning every field breaks on changes nobody would notice; `like(anything())` everywhere pins nothing.
4. Publish it to the broker with the consumer's version. An unpublished or unversioned contract protects nobody.

## Verify it, on the provider

1. Fetch the contracts by the consumer version selectors `mainBranch` and `deployedOrReleased`. Which consumers exist: `pact-broker list-latest-pact-versions --broker-base-url "$PACT_BROKER_URL"` (every provider; read this one's rows).
2. Start the **real** provider, with a handler that sets up each `state` and cleans up after itself.
3. Replay every interaction and keep the machine-readable result (JS `verifier.verify()`, JVM `./gradlew pactVerify`, Go `pact-provider-verifier … --format=json`).
4. A mismatch names the interaction, what differs and the consumer's call site. It fails the build; it is never a warning.
5. Before a deploy: `pact-broker can-i-deploy --pacticipant <provider> --version <sha> --to-environment production`. Red stops the deploy.

Stop when an interaction has no consumer call site, the contract was written from the provider's side, `can-i-deploy` is skipped, a contract has no consumer version, or you would write "contracts pass" with no replayed count.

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
