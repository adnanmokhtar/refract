---
name: error-tracking-scan
description: "Use when asked to check Sentry or any error tracker, or why a crash or a 500 never showed up: no release or environment, no process hook, unreadable stack frames, uncaptured 500s."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: error-tracking-scan

Find the errors the tracker never sees, cannot tie to a release, or cannot read. Read-only.

## Run it

`bash <this skill's folder>/scripts/error-tracking-scan.sh [root ...]` from the repository root: hits under one heading per class (the number
is the class below), then the classes with no hit. `NOT-RUN` means that class was not looked at. Without Bash, or on about 40 files or
fewer: read every file whole and put each class's question to it. Browser and mobile code is in scope.

**Gate.** No tracker in `0a`: §1 and §3 are `N/A (no tracker SDK)`. §2 and §4 still run, because a crash needs a log or a tracker.
Judge every process in `0b`, not only the API. A spread or a factory in the init hides its keys: read it once. SDK defaults:
[`references/sdks.md`](references/sdks.md), only the row of the SDK you found.

## A hit is a finding when all four hold

1. A production process or a shipped bundle loads it. A development init and a CLI do not count.
2. The failure really happens there.
3. Nothing already supplies it: the release or environment in the manifest production loads, an SDK that installs the hook by
   itself, a filter that captures or logs the cause.
4. A test transport shows the event missing or incomplete, or two places prove it: the init and the config that feeds it.

## The classes

**§1 No release or environment** (medium). Each init, in each bundle and process: which deploy does an event belong to, and does staging
count as production? Server: an init with neither, and no `SENTRY_RELEASE` or `SENTRY_ENVIRONMENT` in the manifest. Browser: nothing
injected at build time. A fixed `environment: 'production'` in a bundle that staging also ships is the same fault.

**§2 A process that dies in silence** (medium; high in a worker or consumer). An unhandled rejection, a panic in a goroutine or a failed
background task reaches no fatal log line and no tracker. A framework's `recover` covers handler goroutines only. Safe: an SDK that
installs the hooks, loaded in this process before work starts; `process.on('unhandledRejection', ...)` that logs the error and exits.

**§3 Frames nobody can read** (medium). A production bundle with a tracker, and no source maps, or maps built and never uploaded.
Look for the upload in the build config, the package scripts and CI. A release name that differs between build and init is hardening when the
plugin or `sourcemaps inject` adds debug ids. `sentry-cli sourcemaps explain` was removed in version 3.

**§4 A 500 that nobody records** (medium; high when it is the path's only signal). A global filter, advice or error middleware turns an
exception into a 5xx and neither captures it nor logs it at error. Read its 5xx branch, and any base class it calls. Safe: the SDK's
own framework filter, when it is registered.

## Not graded here

A DSN in client code is public by design: never report it. An auth token in source: security `secret-scan-method`. What an event carries
(`sendDefaultPii`, `dataCollection`): `data-exposure-scan` § 6. Maps served to the public: `xss-scan` § 13. A stack missing from a log
line: `log-signal-scan` §2. A swallowed error: code-quality `error-handling-scan`. Lost events at exit and tracker sampling:
`trace-propagation-scan` §5, §9. Native symbol upload has no owner: list it. "Too many events" is `NO-DATA(tracker)`.

## Prove it

Start the SDK through the project's own init with production's environment, and record what it would send (`beforeSend` that stores the event and
returns null, or the test transport). §1: the event carries both fields. §2: start the real process, raise a rejection or a panic
in a spawned task, expect one event or one fatal line with the stack. §4: a throwing route gives one event, a 404 gives none. §3 needs one
real event: without a backend it is `NO-DATA(tracker)`, with the `inject` and `upload` commands written out. It fails before the fix.
Recipe: search `V202` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). Never fix by dropping events (`sampleRate: 0`,
`enabled: false`, `ignoreErrors` for everything).

## Output

The gate, one line per finding, one line per class, all four:

```
gate: open (web/package.json:9 @sentry/react 10.17)
worker/src/main.ts:5 [report-with-fix] high §2: the worker has no unhandledRejection hook and no tracker, so a rejected job ends the process with text on stderr.
  Fix: log { err } at fatal in process.on('unhandledRejection'), then exit. Proof: V202, 0 fatal lines today.
Class coverage: §1 checked (3 inits, 1 finding) · §2 checked (4 processes, 1) · §3 checked (1, 0), frames NO-DATA(tracker) · §4 checked (2, 0)
```

`[report-flagged]`: one link is unproven (an environment set outside the repository), and the line names it. A high finding is confirmed only by
a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass
and mark it `self-verified`.
