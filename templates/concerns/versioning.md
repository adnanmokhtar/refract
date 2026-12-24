---
name: versioning
description: Cross-cutting compatibility rules; every surface with a consumer must be able to change without breaking it
kind: rule
concern: C10
---

# Versioning / Compatibility

## Hard rule

A surface with a consumer it does not deploy changes without breaking it. That takes a **declared contract**, a **written definition of breaking**, and a **way for the old consumer to keep working**. An app not updated, a queue consumer on the last deploy and a cached bundle are such consumers.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `admin` | a renamed filter breaks saved views in silence |
| `feature-flags` | a flag's values change meaning while old readers are live |
| `forms` | a new schema orphans saved drafts; no version on the draft |
| `import` | a renamed column breaks every customer's template at once |
| `real-time` | old clients get a shape they cannot read and drop events |
| `settings` | old values fail the new validation on the next write |
| `streaming-delivery` | the manifest changes while people are watching |
| `webhook` | a field removed with no version to pin |

## What breaks

- **Breaking**: remove a field, narrow a type, require a new input, change what a value means, tighten validation.
- **Not breaking**: an optional field, a wider type, a new value in an enum consumers were told is open.

A project that has not written this down has one finding, not many.

## The usual miss, by kind of project

- **`server`**: a queue message changed in the middle of a rollout
- **`browser`**: assuming every client reloaded
- **`mobile`**: a server change that breaks the shipped app; keep a minimum version and serve older ones
- **`cli`**: a renamed flag breaks every pipeline; keep the old name with a warning

## Fixes

Version the contract · keep the old name · write both · stamp the stored shape · declare breaking · set the oldest supported version · agree the version on connect.
