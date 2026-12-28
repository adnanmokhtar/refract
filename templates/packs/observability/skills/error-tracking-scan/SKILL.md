---
name: error-tracking-scan
description: "Checks Sentry or any error tracker: why a crash or a 500 never showed up, no release or environment, no process hook, unreadable stack frames. Not what went wrong in production today (/triage-errors)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: error-tracking-scan

Find the errors the tracker never sees, cannot tie to a release, or cannot read. Browser and mobile code too. Read-only.

**About 40 files or fewer: read every file whole and put each class to it.** Larger: `bash <this skill's folder>/scripts/error-tracking-scan.sh [root ...]` from the repository root; the group number is the class. `NOT-RUN` was not looked at.

**Gate.** No tracker in `0a`: §1 and §3 are `N/A (no tracker SDK)`; §2 and §4 still run, because a crash needs a log or a tracker. Judge **every process** in `0b`, not only the API. What the SDK does by itself: [`references/sdks.md`](references/sdks.md).

## Classes (the number is the §)

1. **No release or environment** (medium), per bundle and process, after reading the manifest production loads. A fixed `environment: 'production'` in a bundle staging also ships is the same fault.
2. **A process that dies in silence** (medium; high in a worker or consumer). A framework's `recover` covers handler goroutines only. The SDK's hooks count only when loaded in **this** process before work starts.
3. **Frames nobody can read** (medium): maps built and never uploaded. A release name that differs between build and init is only hardening when the plugin or `sourcemaps inject` adds debug ids.
4. **A 500 that nobody records** (medium; high when it is the path's only signal). Read the 5xx branch of the global filter **and any base class it calls**.

Not here: a DSN in client code is public by design, never report it. A token in source → security `secret-scan-method`. What an event carries (`sendDefaultPii`, `dataCollection`) → `data-exposure-scan` § 6. Maps served to the public → `xss-scan` § 13. A log line with no stack → `log-signal-scan` §2. Events lost at exit, tracker sampling → `trace-propagation-scan` §5, §9. Native symbol upload has no owner here: list it. "Too many events" is `NO-DATA(tracker)`.

## Prove it

`V202` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): the project's own init with production's environment, recording what it would send. §2 in the real process. §3 needs one real event: with no backend, `NO-DATA(tracker)`, the `inject` and `upload` commands written out. Never fix by dropping events (`sampleRate: 0`, `enabled: false`, `ignoreErrors` for everything).

## Output

The gate, one line per finding, one per class, all four:

```
gate: open (web/package.json:9 @sentry/react 10.17)
worker/src/main.ts:5 [report-with-fix] high §2: the worker has no unhandledRejection hook and no tracker, so a rejected job ends the process with text on stderr.
  Fix: log { err } at fatal in process.on('unhandledRejection'), then exit. Proof: V202, 0 fatal lines today.
Class coverage: §1 checked (3 inits, 1 finding) · §2 checked (4 processes, 1) · §3 checked (1, 0), frames NO-DATA(tracker) · §4 checked (2, 0)
```

`[report-flagged]` names the unproven link (an environment set outside the repository). A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
