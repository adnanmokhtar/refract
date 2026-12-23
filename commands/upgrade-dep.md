---
description: Upgrade one dependency, framework or runtime to a named version, any stack, and prove nothing broke. Use for 'upgrade X to N', 'bump the major', 'move to Tailwind 4', 'get us off Node 18', 'take the security updates'. Not a V1→V2 port (/migrate), not a list of what is vulnerable (/dependency-vuln-check).
compatibility: Any stack. Needs the package manifest under version control and a clean tree. A runtime upgrade also needs the CI, container and deployment pins to be in this repo, or it stops.
kind: command
pack: orchestration
version: 2.0.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /upgrade-dep <target>[@<version>] | --all | --security [flags]

An upgrade claims that nothing else changed. Two things make the claim checkable, and the run stops without them: **the vendor's own list of breaking
changes** for these versions, never memory, and **an oracle**: something that ran green before and fails if the upgrade broke anything.

The rare parts are in [`upgrade-dep-full.md`](../templates/snippets/upgrade-dep-full.md) (`.claude/templates/snippets/`, else
`~/.claude/templates/snippets/`): your ecosystem's row in § *Ecosystems*, § *Runtime* for a runtime, § *Recorded baseline* for a major.

## Flags

| Flag | Effect |
|---|---|
| `@<version>` | The exact target. Default: the current stable release |
| `--all` | Every outdated **direct** dependency, in batches, up to `--max-class=<patch\|minor\|major-lib>` (default `minor`); majors above it are listed, not taken |
| `--security` | The **smallest** version that clears each advisory, its ID cited |
| `--runtime` | The target is an interpreter, SDK or toolchain |
| `--stay-on-major` | The newest version inside the current major |
| `--ecosystem=<name>` | When two manifests declare the name |
| `--oracle=<command>` | The oracle, when it cannot be found |
| `--no-codemod` | Do every item by hand; say why |
| `--no-guide` | Go on with no vendor guide; it goes under `Not validated:` |
| `--allow-prerelease` · `--relock` · `--allow-dirty` | A beta · a whole new lockfile · uncommitted changes. All off by default |
| `--dry-run` | Class, guide, oracle, checklist, and the card for a major. Writes nothing |

## 1. Classify, and print it

Find the manifest that declares it: `package.json`, `composer.json`, `pyproject.toml`, `requirements.txt`, `pubspec.yaml`, `Gemfile`, `go.mod`, `Cargo.toml`,
`build.gradle` / `pom.xml`, `*.csproj`, `Package.swift` / `Podfile`. A missing probe is no stop: read the manifest and the registry and say so.
Name the version now, the target, direct or transitive.

| Class | What | Shape |
|---|---|---|
| patch | `x.y.Z` | one commit for the batch |
| minor | `x.Y.z` | one commit per package; count deprecation warnings before and after |
| major-lib | a library the app calls | alone; the guide's list closed item by item |
| major-framework | what the app is built inside: router, ORM, UI framework, CSS engine | alone, with its config and its own packages |
| runtime | interpreter, SDK, toolchain | alone; **every pin moves together** |

`0.x` treats a minor as a major. **Never two majors in one run**: neither could be reverted. Several majors apart: one at a time, each with its own guide, commits and check.

## 2. Before you change anything

1. Clean tree, manifest and lockfile both tracked, on a branch of its own.
2. **Read the guide**: upgrade guide, release notes or changelog for exactly this span. Keep the link. Turn it into a checklist: every
   removed, renamed or changed thing, and every changed **default**, which no compiler sees. None found for a major: stop.
3. **Peers**: does every plugin, type package and first-party package have a release for the target, and does the target run on the runtime that
   CI, the image and production declare? A peer with none is its own row: replace, drop or pin. Never force a peer conflict.
4. **Choose the oracle and run it now**, on the old version. It must be green:

| Project | The least that counts |
|---|---|
| `backend-*` | tests; the app **boots**; the list of routes is the same; the API contract is the same; a migration dry run is empty |
| `frontend-*`, `mobile-web` | types and production build; every route opens with no console error; key screens look the same; bundle size |
| `mobile-rn`, `mobile-native` | **Both** targets build, iOS and Android; tests; the first screen opens on a simulator |
| `library-*` | exported names and types compared; one real consumer builds |
| `cli-*` | recorded output of the documented commands; `--help` compared |
| `data-*` | one batch end to end: row counts and output schema |

   Nothing there: propose the cheapest one, build it, commit it **first**, on the old version. A check written after the upgrade proves nothing.
   Red before the upgrade: stop and name the failure.
5. **A major or a runtime: the person decides first**, on a card ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 8): why move (an advisory, end of
   support, a feature needed), and stay, newest in this major, or the named major, each with its cost from the checklist and what it delays. No reason to
   move: recommend staying. Key `upgrade:<name>@<major>`, kept in `ai/dynamic/decisions-pending.md`; an answer already there, or in the task's brief, is not asked again.
   `askPolicy` says who picks; what cannot be undone in a day is always asked; an unattended run returns `NEEDS_INPUT`. Patch, minor and
   `--security` inside the major need no card.

## 3. Upgrade

One kind of change per commit, in this order:

```
0  chore(decision): <key>                      the card's answer, when there was one
1  chore(deps): <name> <from> → <to>           manifest and lockfile only
2  chore(codemod): <tool> output, verbatim     nothing by hand in this commit
3  fix(<area>): <breaking-change item>         one per checklist item
4  chore(config): re-shape <file> for <name> <to>
```

- When the vendor's codemod must run before the version bump, swap 1 and 2. Only the vendor's own codemod; never invent one. None exists: say so and
  close the list by hand.
- The lockfile moves by the smallest edit. A new version range is not widened on the way.
- **Close every row of the checklist**: `applied` (`file:line`), `not applicable — <why>`, or `TODO`. Search the whole tree for each removed
  name: configs, scripts, templates, tests, CI and docs too. A changed default needs its own check, or is set back explicitly.
- Another package's major that comes along is a follow-up command, not part of this diff, unless the guide requires it.
- By hand, follow the sibling code. New idioms in code the upgrade did not touch are `/align`, later.

## 4. Prove it

Run the same oracle and set the results side by side: tests, routes, contract, screens, size, **deprecation warnings**. Green but noisier is a finding. Say what the
oracle did not reach: 34 routes that open are not 34 that work. For a major or a runtime, use the feature that leans on the package hardest as a
person would, and send the diff without the codemod commit to one `code-reviewer`, with the checklist. None installed: say `UNREVIEWED`.

A library whose own public surface changes: stop and ask, keep the old name for one release or break it.

## 5. Report

```
Upgrade complete

Target:        tailwindcss  3.4.17 → 4.1.13      class: major-framework
Guide:         <link>
Oracle:        build + types + 34 routes open + 12 key screens
Codemod:       npx @tailwindcss/upgrade — 142 files, committed as it came
Checklist:     9 items: 6 applied, 3 not applicable (listed)
Result:        build ✓ · types ✓ · 34/34 routes · 12/12 screens same · warnings 0 → 0 · CSS 118KB → 71KB
Commits:       5

Not validated: 2 plugins have no v4 build; their pages open, their behaviour was not tried
Risks:         <what stays behind, by name>
Revert:        git revert <first>..<last>   (codemod alone: <sha>)

Actionable next steps:
  /upgrade-dep <plugin-a> --dry-run
```

The last three are on every report, also when all is green. Each stopped row, skipped plugin and waiting major gets a command to paste
([`actionable-next-steps.md`](../templates/snippets/actionable-next-steps.md)). An advisory with no fixed version: say so, with the
mitigation, never a version that does not exist.

Nothing is merged, released or run against a shared database: that is the person's.
