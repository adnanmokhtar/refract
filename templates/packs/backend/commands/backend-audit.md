---
description: "Use when asked to audit, review or check a backend, an API or a service, whole or one module, before release or handover. Reads every file for anything wrong, then asks every backend fault class: validation, errors, HTTP answers, money and dates on the wire, jobs, state changes. Read-only; ends with a verdict."
kind: command
pack: backend
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /backend-audit [base-branch | module dir] [--whole-repo] [--classes=<validation|edge|http|wire|jobs|transitions>] [--live=<base-url>] [--spec=<path>]

Finds what is wrong in a backend. Changes no code. To fix: `/backend-fix`.

## How to run

1. **Scope.** A module, the diff against the base branch, or the whole repository: all code, settings, schema, API spec and CI files; not tests, generated or vendored files. Count them.
2. **Read every file whole, freely, first.** Before any question or script, note everything wrong, of any kind, with `path:line`: what would you object to as the person who runs this in production? Follow values from sender to reader.
3. **Then put the questions below to each file, for what you did not see.** Open the list of every language found, `references/<node | python | go | jvm-dotnet | ruby-php | rust>.md`, in `validation-boundary-scan` (VB), `edge-error-scan` (EE), `http-contract-scan` (HC; also `graphql.md`), `wire-format-scan` (WF), `job-lifecycle-scan` (JL); for a state library `state-transition-scan/references/libraries.md` (ST). They say what each framework does when nothing is set. Most faults are something missing: ask every app, create, list, optional field, error class, job and schedule. One correct sibling clears nothing. Reopen a file only for a line.
4. **Refute, never thin out.** Drop a note only when you can quote what makes it right: a caller, base class, guard, setting, framework default at the declared version or a comment saying it is meant. In doubt it stays, as `Unconfirmed`. Small, repeated or in no class is no reason to drop it.
5. **Print everything that stands**, then ask once more: what else is wrong that no question named?

**About 60 files or fewer:** do it all yourself. **More:** split the files, not the classes, among at most four helpers, by feature, so a sender and its reader stay together. Each gets its files, the start-up and shared files, this page and its languages' lists, and does steps 2 to 4 in that order. Meanwhile run `validation-boundary-scan/scripts/wiring-map.sh` and each skill's `scripts/<skill>.sh`; at the end check only the lines no helper mentioned. Every line a helper returns goes in the report; join only the same fault in the same place, and judge again only where two disagree. Read what no helper read.

## The questions

**Settings, start-up, error handler: once per app**
- EE §6 Which shared error handler is registered? None: every error leaves in its own shape. One: what never reaches it (unknown route, broken JSON, validation)?
- EE §1 Does a catch-all turn the framework's 400, 404 or 415 into a 500, or everything into a 400?
- EE §2 List every error class the project defines and the ORM throws (not found, unique, foreign key, null, stale): which has no arm? Is each class imported from the library that throws it?
- EE §3 Does the handler call an API the installed adapter does not have?
- EE §4 What recovers a panic, a rejected promise or a middleware without `await`?
- VB §8 What does the validation step not cover: consumers, sockets, raw routes, custom decorators?
- WF §1, §7 A setting that turns decimals into floats, or drops an offset?

**Each route and its handler**
- HC §1 A create: 201 and a `Location` to the new row? An action: 200, not a default 201? A 204 with a body?
- HC §2 An unknown id: 404, or 200 with `null`? Read the declared return type of every read by id: `| null` is the answer 200.
- HC §7 A list: which order, ending in a unique column? A page size maximum? Total with the same filter? Cursor with every sort key?
- HC §4 A GET that changes state, queues or sends?
- HC §5 PATCH: does an omitted field keep its value? PUT: does it replace?
- HC §6 `Idempotency-Key`: stored per caller, compared with the body, safe for two at once?
- HC §8 A bulk route: does a failed item still answer plain success, or leave half a batch?
- HC §3 A wrong content type or method: refused with 415 or 405, or acted on? Any body parser registered for `*` or `*/*`, in the app or in one plugin?
- HC §13 An upload: does a decision need a field that can arrive after the file? Marked complete before the size is checked?
- EE §5 After each error answer, is there a `return`? Is a reply sent twice, or never?
- EE §7 An exception built from a raw object or string that breaks the error shape?
- HC §11 A route pattern, nested filter, hook or loader this version ignores or shares?

**Each request type and each value read by hand**
- VB §1 Is the body a type the check can see, or an interface, array, raw map or union (`X | null` counts)?
- VB §2 Is every nested object checked, and every list item, not only the list?
- VB §3, §4 What do `"false"`, `""`, `"12abc"`, `3.7` and a missing number become? Also in environment settings.
- VB §5 Each optional field, one by one: send `null`. Which method or NOT NULL column gets it? Report it at the field's own line.
- VB §6 A misspelt key: refused, or dropped in silence? Does a body id override the path's?
- VB §7 Each single value a handler takes by name, from query, body or header: does any rule run, and what if it arrives as an object or an array?
- VB §9 None, one, many, too many: same type, and a maximum?
- WF §6 A time with no zone, an impossible date, a day held as an instant?

**Each response, mapper, payload and export**
- WF §1 Money: a decimal string or minor units, or a float that loses scale?
- WF §2 A 64-bit id or amount that becomes a JavaScript number, or a `BigInt` that breaks JSON?
- WF §3 Does a response schema change or drop a value the handler returns? Where only marked fields leave, is every field of the class marked?
- WF §4 Is the rounding mode written, and the one the charge uses?
- WF §5 A float amount in a queue, event, cache or provider call?

**Each job, task, consumer and schedule**
- JL §2 If its record was deleted before it ran: one quiet finish, or an error, retries and a dead letter?
- JL §5 No process up at its time, or woken late: is the run made up? What is this scheduler's default?
- JL §4 Can the next run start before the last ended?
- JL §6 Which zone decides its time, and does a clock change skip or double it?
- JL §7 When it throws, who sees it? Is a status left "running", an error logged and called success, a result someone polls for that the job is set not to keep?
- JL §1 Does the payload carry a whole record instead of its id?
- JL §3 Take each field and argument the worker reads, required ones first: does every sender set it, with the same name and type? Do jobs queued before a deploy still fit?

**Each status change**
- ST §1 Is an illegal event ignored while the caller goes on to pay, send or answer "done"?
- ST §2 Can a final state be left, by a wildcard or a direct write in a job or webhook?

**Each outbound call**
- EE §8 Does a provider's 401, 404 or 429 leave as ours?
- HC §12 Is the body or stream closed on every path, and a redirect of a POST refused?

**Spec and CI**
- HC §10 Do spec and code agree, field by field, on required, type and status? Can the check fail (`oasdiff breaking` needs `--fail-on ERR`)?
- HC §9 Deprecated routes: `Deprecation: @<epoch seconds>` (not `true` or a date), and a `Sunset` date not before it?

**Anything else**: permission, tenant, secrets, transactions, races, queries, timeouts, plain logic, dead settings. Report it like the rest, class `other`.

## Proof

Reading both ends is enough to report. Send requests only to `localhost` or a `--live` address the user says is not production; never write shared data.

## Report

```
## /backend-audit: <NO-GO | GO-UNVERIFIED (<n>) | GO>   scope=<…>   <framework and versions> · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class §n | other>  <what goes wrong, for whom, when>. Fix: <in the project's own helper>. Verify: <request or test>
Unconfirmed: <path:line>  <class §n>  <open link> · <request that settles it>
Verification: <n> candidates → <n> findings · <n> unconfirmed · <n> refuted
Classes: VB §1 <found n | none | N/A why | not run why> … ST §2 · other <n>
## What to do next
```

- **Every confirmed finding gets its own line**, opening with its `path:line` (something missing: the line that needs it), low ones too, worst first. Each line stands alone: name the field or call, the value or moment that breaks it, and the harm; never "same", a bare label or a shortened path. Never a count or "and similar" in place of lines; a repeated fault lists every place.
- BLOCKER: wrong money or data, service down. HIGH: fails in ordinary use. MEDIUM: edge case, broken promise. LOW: small, real.
- **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: none, but n open items (unconfirmed HIGH, class not run, file not read). **GO**: neither.
- Name the files not read: they are never "none".
- What to do next: the fixing order, requests to run, then `/backend-fix`.
- Can write: save it as `ai/audits/<YYYY-MM-DD>-backend.md`, which `/backend-fix` reads.
