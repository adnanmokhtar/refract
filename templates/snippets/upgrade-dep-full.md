---
purpose: The parts of /upgrade-dep one run needs only for its case — the row of the ecosystem it is in, the pins a runtime upgrade moves together, and the recorded behaviour baseline of a major. commands/upgrade-dep.md names the section to open.
---

# /upgrade-dep: by case

## Ecosystems

Read your row only. Where a probe is a plugin that is not installed, read the manifest and the registry instead and say so. The codemods are the
vendor's own; check the guide for the exact name and flags of this release.

| Ecosystem | Manifest + lock | Outdated / advisories | Vendor codemod |
|---|---|---|---|
| Node (npm, pnpm, yarn, bun) | `package.json` + the lockfile in the tree | `<pm> outdated`, `<pm> audit` | `npx @tailwindcss/upgrade`, `npx @next/codemod`, `npx types-react-codemod`, others named by the guide |
| PHP | `composer.json` + `composer.lock` | `composer outdated --direct`, `composer audit` | Rector with the release's rule set |
| Python | `pyproject.toml` or `requirements*.txt` + the lock | `pip list --outdated`, `pip-audit` | `django-upgrade`, `pyupgrade`, `ruff --fix` |
| Dart, Flutter | `pubspec.yaml` + `pubspec.lock` | `dart pub outdated` | `dart fix --apply` |
| Ruby | `Gemfile` + `Gemfile.lock` | `bundle outdated`, `bundle audit` | `rails app:update` |
| Go | `go.mod` + `go.sum` | `go list -m -u all`, `govulncheck` | `go fix`; a new major is a new import path |
| Rust | `Cargo.toml` + `Cargo.lock` | `cargo outdated`, `cargo audit` | `cargo fix --edition` |
| JVM | `build.gradle*` / `pom.xml` + lock or version catalog | `gradle dependencyUpdates`, `mvn versions:display-dependency-updates` | OpenRewrite recipes |
| .NET | `*.csproj` + `packages.lock.json` | `dotnet list package --outdated`, then `--vulnerable` | `dotnet upgrade-assistant` |
| Swift, iOS | `Package.swift` / `Podfile` + its lock | `swift package update --dry-run`, `pod outdated` | Xcode's migrator |

## Runtime

A runtime moved only on this machine is green here and red in CI or in production. Every pin that exists in the repo moves in one run, and the report names each:

- version files: `.nvmrc`, `.tool-versions`, `.python-version`, `.ruby-version`, `.sdkmanrc`;
- manifest limits: `engines`, `packageManager`, `"php"`, `requires-python`, the Dart / Flutter SDK limit, `<TargetFramework>`, Gradle's toolchain;
- every `FROM` in every Dockerfile, and compose files that pin a tag;
- CI: version matrices and setup steps;
- deployment: buildpack, serverless runtime name, platform setting.

A pin outside the repo (a cloud console, a base image built elsewhere) cannot be moved here: name it under `Risks:` with what breaks if it stays. A library
that needs a newer runtime than CI, the image or production declares: stop; the runtime goes first, in its own run.

Native modules are rebuilt, and the app is started from the new image, not only from the new local runtime.

## Recorded baseline

For a major, beside the oracle. Before the edit, on the old version:

1. Run the testing pack's `characterize` skill over the code the checklist touches.
2. `bash .claude/scripts/baseline-capture.sh capture --paths=<touched paths>` writes `.claude/baselines/<sha>/`, with every registered baseline in scope
   (API spec, schema, screens, evals).

After it: `python3 .claude/scripts/behavior-diff.py --gate=G14 --ci --base=<sha before the upgrade>`, and `--gate=G4` when a `performance` entry is in
scope. Each DIFF is a checklist item still to fix, or a change the vendor documents, named in the report. **Never record a baseline again to go green.** Report it as
`Behaviour:     G14 PASS — <n> entries same`.

Not there: `Behaviour: not characterized (testing pack absent)`, or `(not installed — /setup-project --refresh)`, under `Not validated:`.
