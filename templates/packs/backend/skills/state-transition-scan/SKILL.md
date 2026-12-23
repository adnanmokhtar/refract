---
name: state-transition-scan
description: "Use when asked to audit, review or check a state machine, a status workflow or its transitions, or when an order, payment or booking moved when it should not have. Finds illegal events answered as success and final states that can be reopened. Read-only."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: state-transition-scan

Finds state changes the graph forbids that still go through: the library stays quiet, the caller does not look, and money or a message follows.

## Run

1. **Find every machine.** With a shell: `bash <this skill's folder>/scripts/state-transition-scan.sh <server and worker roots>` from the repository root. `ST0` lists the machine definitions, `ST1` and `ST2` are hits, `STR` are counts for other skills. A failed lane was not looked at. Without a shell, or for about 40 files or fewer: read every file whole.
2. **Write its graph down**: states, final states, events, guards. Source, in order: the business pack's graph for this run (`$OUT/graph/edges.tsv`, `states.tsv`), `ai/business-flows.md`, the machine's own final markers. A final state you inferred makes the row unconfirmed.
3. **Open `references/libraries.md`**: what each library does with an illegal event. For a library not there, read its installed source.
4. **Follow each event to its callers**: HTTP, job, webhook, admin action. Read what the code does on the lines after the event. A helper may check the result one call away: read it first.

No library machine: §1 and §2 are `N/A`. Still ask both questions of a hand-written status change where you meet one, and give it the owner below.

Report when the machine drives a saved server record, the pair is forbidden by a named graph, and nothing checks the result. Cite the setting or call, the library and version, the pair, the entry point and what follows.

## Classes

**§1 An illegal event answered as success.** The library is set, or defaults, to ignore an event the state does not accept, or a failed guard returns false, and the caller carries on: it answers "done", calls the payment provider, sends the mail. Look for a quiet setting (`ST1a`), a send with no question first (`ST1b`), a dropped error or result (`ST1c`, `ST1d`), a guarded trigger whose return value is unused (`ST1e`). Safe: the result, the allowed-check or the new state is read before anything else happens; a machine in a user interface; the default that raises, mapped to 409 or 422. Prove (V350): every state with every event, through each entry point: refused, and no row, job, provider call or mail. High; blocker when money moves.

**§2 A final state can be left.** A wildcard source, a transition with no source, or a job, webhook or admin path that writes the status past the machine (`ST2a` to `ST2c`). Refunded becomes paid again. Safe: sources that exclude final states; an audited reopen the graph declares; a field that refuses direct writes. Prove (V350): each final state with every event: nothing changes. High.

## Another skill's class

The graph itself is `lifecycle-scan`'s (`@workflow-integrity` judges it); a status decided in memory and saved without a condition is database `transaction-scan` §8; effects before the commit are its §1; a status taken from the request, a skipped step or a late provider event is security `logic-race-scan` §3 and §5; a silent `default` on a status is code-quality `correctness-smell-scan` §5; the status code of the refusal is `edge-error-scan` §2. One line naming the owner; if its pack is not installed, report it here as an ordinary finding.

## Output

```
state-transition-scan: <library and version | none> · <n> machines · graph <source> · script | read by hand
<file:line>  <severity>  §<n>  <state> × <event> via <entry point> → <answer and effect>. Fix: <in the project's machine or handler>. Proof: V350 <ran | not run>
Unconfirmed: <file:line>  §<n>  <the pair that settles it>
§1 checked (<machines> → <findings>) · §2 …     (or N/A <reason> · not run <reason>)
Routed: <owner> (<n>) …
```

One quiet setting is one finding with its entry points listed. A unit test of the machine alone proves nothing about what the handler does next. Never hide a row instead of fixing it: a caught refusal answered 200, a final state added as a source, a guard removed because it returns false.
