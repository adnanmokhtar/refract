# `project_kind:`: which kind of project an artifact is for

A track is a whole folder, but half of `performance` is about browsers and half about servers. Without this key a headless API got 17.6% of its installed text about page loads and INP.

```yaml
project_kind: browser        # one of: browser | server | mobile | cli | any (default)
```

| Value | Installed when the target has |
|---|---|
| `any`, or no key | the track selected, nothing more |
| `browser` | a rendered UI |
| `server` | a server or API layer |
| `mobile` | a native, React Native or Flutter layer |
| `cli` | a command-line binary as its main deliverable |

An artifact of another kind is **declined, not missing**: never a coverage gap, never proposed again.

## The target's kinds

`scripts/detect-project-kind.sh` prints a SET: a fullstack monorepo is `browser server`. It reads dependencies in the root `package.json` and in every workspace member, because a monorepo's root declares only
build tools.

- `browser`: a frontend framework, a `.vue` / `.tsx` / `.jsx` / `.svelte` file, or an `index.html`.
- `server`: a backend framework, a Dockerfile that EXPOSEs a port, or `main.go` / `manage.py` / `artisan`.
- `mobile`: `react-native` / `expo`, `pubspec.yaml`, `*.xcodeproj`, or `android/build.gradle`.
- `cli`: a `bin` map, `[project.scripts]` / `console_scripts`, or `cmd/` beside a `go.mod`.

**Nothing detected: every kind matches.** A repo nobody can read must not lose half its artifacts in silence.

## When to add the key

Only when the artifact is *unusable* on another kind, not when it is merely most useful on one. Queue backpressure helps a browser app that talks to a queue: no key. Measuring INP in a browser is nothing to a service:
`browser`.

`scripts/validate-pack-consistency.sh` fails an unknown value; `scripts/lint-setup-contracts.sh` rule 5 fails an artifact that is plainly browser-only and has no key.
