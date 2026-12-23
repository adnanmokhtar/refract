---
name: smoke-verify
description: "Use for \"does the app still start\" after a refactor, a dependency change or any sweep, as its last step. Starts the app for real (web, server, command line, mobile, library, data pipeline) and fails when it does not come up. Green tests do not show broken wiring, unregistered routes, import cycles or config that throws at start."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: smoke-verify

Start the app and watch it come up. Last step of `/optimize`, `/audit`, `/align`, `/migrate`, `/refactor` and `/quality-fix`, after the final change and before anyone says done.

## 1. Pick the check

Command from `ai/stack.md` § Scripts, by `PROJECT_KIND`:

| Kind | Start | It passes when |
|---|---|---|
| `frontend-*` | `dev-server-start` (`.claude/skills/dev-server-start/SKILL.md`) when installed, else the dev script | the index route answers 200 **and** the page renders with no error in the console |
| `backend-*`, `api-*` | the server on a free port, against local services only | it stays up past start-up, health (or `/`) answers below 500, and one route of the changed module answers something other than 404 |
| `cli-*` | the entry with `--help` or `--version`, plus the changed subcommand's `--help` | exit 0, no stack trace |
| `mobile-*` | the bundler or the build | bundler ready, or build exits 0 |
| `library-*` | import every public entry, from the **built** package, in a throwaway script | import exits 0 |
| `data-*` | the tool's own check (`dbt parse`, `dagster definitions validate`, an Airflow import check); else import the pipeline module; else one row in, throwaway output | exit 0 |

A worker or scheduler with its own entry is started too: it has its own wiring. A repo with several apps: each app the change reaches.

**Never against production or shared data.** Read which database, queue and keys the start command uses. Start-up may run migrations or jobs: if they are not local, stop and say so.

## 2. Run it

Time limit 60 seconds unless the app is known to need more. Keep all output. Stop on pass or at the limit. Then stop the processes **you** started and remove the throwaway script.

## 3. Decide: one of three, always reported

- **PASS:** the signal in the table was **seen**. Report the address and status, or the exit code.
- **FAIL:** it exited, threw or never got there. Paste the **first** error as it is, and name the likely kind: wiring, route not registered, import cycle, config, build. The sweep stops. Missing local services or keys: see whether the base commit starts, in a second checkout (never by stashing). It fails there too: `WARN [no-boot-path]`.
- **WARN [no-boot-path]:** nothing to start, or it cannot be started here. Name what is missing. It is never left out, and never a pass.

`--no-boot-check` is only for a repo with nothing to run **and** nothing to import. A library is imported: that catches the import cycle an extracted module most often brings.

"Should still start" is not a result.
