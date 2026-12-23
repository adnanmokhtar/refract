# Parity tests for a screen

Open this in step 1 when the feature is a page, component or flow. Use the project's own runners.

| Shape | Test |
|---|---|
| Page with its logic inside | mount it with fake services, drive it, compare requests, store writes, navigation and messages with the contract |
| Logic moved to a hook, composable or store | record that unit's answers, plus one page smoke test. Prefer this: move the logic out while porting |
| Reusable component | one snapshot per state (loading, full, empty, error, read-only) and one test per event |
| A flow over several pages | drive V1 and V2 side by side; keep for sign-in, checkout and the like, it is slow |
| Looks | visual comparison, one browser and size, about 0.1% tolerance |
| Accessibility | V2 has no more violations than V1 |
| Languages | render every locale: keys resolve, direction flips, dates, numbers and money format |

Two traps: a project with an auto-import plugin needs the same plugin in the test config, or the first mount fails on an undefined helper. A page that loads its data when a cached route is shown again must be mounted inside the project's route cache, or that load never runs.
