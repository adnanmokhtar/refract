# Contract block — what an agent takes, returns and may touch

Every agent (and every orchestrated command) carries one `## Contract` section, near the top, as a
fenced `yaml` block, read by `scripts/lint-agent-contract.sh`.

```yaml
role: judge                     # judge | proposer | writer
                                #   judge    — grades code or findings; holds no Edit/Write
                                #   proposer — returns a design, ranking or plan; holds no Edit/Write
                                #   writer   — writes exactly the paths in output.writes
inputs:
  required: [scope]             # what the caller MUST pass — paths and ids, never narrative
  reads:    [<path or glob>]    # what the agent reads to do the job
  never:    [<path>]            # judges: what it must not read (the builder's ledger, PR text)
output:
  returns:  <named block | findings.schema.json | verdict.schema.json>
  writes:   none                # or [<path>, …] — a declared write needs the Write (or Edit) tool
  persisted_by: caller          # or hook:persist-review.sh → ai/runs/{run_id}/reviews/{agent}.json
skills:     []                  # skills the body RUNS, each from its page: .claude/skills/<name>/SKILL.md
status:     DONE | INCOMPLETE | BLOCKED | NEEDS_INPUT | SPEC_CONFLICT | UNREVIEWED(<axis>)
verdict:    PASS | CONCERNS | FAIL
severity:   IMPORTANT | NIT | PRE-EXISTING
next:       <who owns the follow-up>
```

## The one vocabulary

| Field | Values | Display aliases an agent may keep printing |
|---|---|---|
| `verdict` | `PASS` · `CONCERNS` · `FAIL` | APPROVE→PASS · REQUEST_CHANGES→CONCERNS · BLOCK→FAIL · GO→PASS · GO-UNVERIFIED→CONCERNS · NO-GO→FAIL · READY→PASS · NOT-READY→FAIL |
| `status` | `DONE` · `INCOMPLETE` · `BLOCKED` · `NEEDS_INPUT` · `SPEC_CONFLICT` · `UNREVIEWED(<axis>)` | — |
| `severity` | `IMPORTANT` · `NIT` · `PRE-EXISTING` | BLOCKER/HIGH→IMPORTANT · LOW/STYLE→NIT |

- **`NEEDS_INPUT`**: a subagent cannot ask the user, so it always returns the exact question and the
  options. The main session asks or, under the project's `askPolicy`, decides a technical one itself or
  parks the piece it holds ([`ask-policy.md`](ask-policy.md) § 3).
- **`SPEC_CONFLICT`** is the implementer's abort when a locked acceptance test and the requirement
  disagree — the alternative to bending the test (`acceptance-contract.md`).
- **`UNREVIEWED(<axis>)`** is what a missing reviewer produces, never replaced by the builder reviewing
  its own work; the caller reports INCOMPLETE.
- A proposer usually omits the verdict.

## What the lint checks (`scripts/lint-agent-contract.sh`)

1. The block is present (ratcheted across the roster; required on every agent that declares one).
2. `output.writes` other than `none` ⇒ `tools:` has `Write` or `Edit`.
3. `skills:` non-empty ⇒ the page says where to read them (`.claude/skills/<name>/SKILL.md`), or the frontmatter preloads
   them. A judge or a proposer never holds the `Skill` tool: it brings the list of every installed skill into each run,
   about 11,000 tokens of a reader's 42,000, and in 200 recorded runs of readers none used it.
4. `role: judge` or `role: proposer` ⇒ no `Write`, `Edit`, `MultiEdit` or `NotebookEdit`.
5. Frontmatter declares `model:`.

Numbers an agent applies (nit caps, loop caps, regression thresholds) are cited by id from
`governance/thresholds.json`, not restated in the contract.
