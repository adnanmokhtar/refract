---
description: "Tests file uploads end to end: does a file arrive, get checked and open again, and are a wrong type, too large, infected or another customer's file refused. Sends real files, to a local or test server only."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /upload-test [--file=<path>] [--size=<n>MB] [--type=<mime>] [--eicar] [--bomb] [--target=<url>]

Send real files through the real path and see what is accepted. Without options: a good file, then the refusals below. `--target` names the server; the default is the local one.

## Stops

- Local or test servers only. Not sure what the address is: ask, do not send. Never production.
- `--bomb` and `--eicar` can stop a worker or raise an alarm for a team: say so and get a yes, unless the server is on this machine.
- Use a test account and its token from the environment. Never print a token or a signed address.
- Remove the test files and records at the end, and list what could not be removed.

## Run

First put `.claude/lenses/file-upload-review.md` to the path: the routes that sign, finish and download, the workers, bucket settings and lifetime rules.

**The good file**: ask, send, finish, wait for "ready" with a time limit, open it by its link; compare type, size and hash. For a photo with place data, look for it in what comes back.

**The refusals**, from a temporary folder:

| Send | Right answer |
|---|---|
| larger than the limit, and larger than it declared | storage refuses, or the check does; never ready |
| HTML named `photo.jpg`, declared `image/jpeg` | not ready; not served as HTML |
| SVG with a script | refused, or never run on the app's domain |
| a name with `../`, quotes, a line break, Arabic | the key is ours; the download name is clean |
| another file to the same signed request after "ready" | the ready file does not change |
| finish or open with another user's and another tenant's session | 404 or 403 |
| open while still waiting; the link after its time | refused |
| finish twice | one record, one job |
| `--eicar` (the standard harmless test file) | never ready, someone is told |
| `--bomb` (tiny file, huge picture) | fails cleanly; the worker still lives |

## Report

```
## /upload-test: <PASS | FAIL (<n>) | PARTLY RUN (<n> not run)>   <target>
| Case | Sent | Answer (status, final state, time) | Right? |
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what someone can do>  Fix: ...  Verify: <case>
Unconfirmed: <path:line>  <open link> · <what settles it>
Left behind: <files, records, or none>
```

A step you did not run is `NOT RUN`, with why; never "OK" from reading the code.
