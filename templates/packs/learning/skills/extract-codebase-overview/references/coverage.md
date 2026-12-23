# Coverage: what each section counts, and check 7

## Population of each section, per member

| Section | `present` | `seen` | Limit |
|---|---|---|---|
| Architecture | source files under the layers walked | files cited | 5 to 10 a layer |
| Modules | folders that pass the module test | rows | 80 |
| Base classes | bases with 3 or more dependents | bases with an idiom written | `parallelism` |
| Data model | entity files matched | rows | 60 |
| API surface | controller and router files | rows | none: must be all |
| Conventions | files in the category | files sampled | 10 a category |
| Cross-cutting concerns | files the signal's searches cover | files cited | none |
| Anti-patterns observed | source files of the member | files matched | none |
| Recent activity | commits in 30 days | 50 | 50 |

A total over all members may be added, never given instead.

`## Coverage` holds: `census_method`, the commit, `walk_scope`, what was taken out and why, `files_cited` and `present` per member, and this table filled in. Never call the number `files_read`: only citations can be counted by someone else.

## Check 7

- `seen` and `present` are both numbers. Missing: fail.
- `seen` below `present` with no `[SAMPLED]` on the heading: fail. Equal with one: fail too.
- Limit "none" and `seen` below `present`: fail, marked or not. Finish the walk, or write a limit.
- In a sampled section, a line marked found must not contain `all`, `every`, `always`, `never`, `throughout`, `repo-wide`, `project-wide`, `consistently`, `the codebase` or `confirmed`. Mark it `[inferred: …; sampled …]`. One exception: a Step 9 line that prints its own `<matched>/<present>`.
- `confirmed` for something said of everything has matched equal to present; else it is `partial`.
- A `[CONTESTED]` row: the two counts together are at most the sample, the sample at most the population, and both sides have a citation.

To fix a failure, count again and write the right marker, once. No `git ls-files` and no `find`: `[EXTRACTION-WEAK: coverage census unavailable]` on `## Coverage` only. Sampled and weak are different things: weak means copy the generic file, sampled means write the specific one with qualified claims.
