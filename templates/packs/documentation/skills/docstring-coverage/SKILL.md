---
name: docstring-coverage
description: "Use to check public doc comments: undocumented exports, comments that contradict the signature, broken doc links. Read-only."
kind: skill
pack: documentation
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: docstring-coverage

The API reference is built from doc comments, so a wrong comment is a wrong reference. A finding names the public symbol, how it is exported, and what is missing or contradicts the code.

**Public** means reachable from the package's entry: `exports`, `main` or `types` and what they re-export; `__all__`, or the names without an underscore in top-level modules; Rust `pub` items reachable from `lib.rs`; Go exported names outside `internal`; Dart `lib/` outside `src/`. Code that no other package imports is advice only.

## Run it

`scripts/docstring-coverage.sh <root>` prints what is published, the convention and gates the repo declares, and a list of public symbols whose comment is missing or contradicts the signature (TypeScript and Python; other stacks need their own tool, in `references/tools.md`). `PKGS=<a,b>` limits the packages. A tool that is absent is `NOT-RUN`.

**Without Bash:** open each published package's entry file, follow its re-exports, and read each export's comment beside its signature, class methods included.

## Classes

### 1. Public export undocumented (DD-1)
No comment on an exported function, class or type of a published package. Judge against the project's own threshold or its recorded number: a drop, or a new export added bare, is the finding; an old backlog is one line with a count. Medium when published, low otherwise. Also look for the gate that hides it: TypeDoc `notDocumented` is off by default, `-Xdoclint:none`, `revive` without `-set_exit_status`.

### 2. Comment contradicts the signature (DD-2)
A documented parameter the signature does not have, a parameter left out while others are listed, a return or an error the body cannot produce, a wrong default or unit. `opts.limit` for a destructured argument and `**kwargs` are fine. Medium.

### 3. Doc link to nothing (DD-3)
`{@link X}`, `[text][pkg.name]`, `` :func:`x` `` that names no symbol. An imported type or another package's documented symbol is fine. Low.

Fine everywhere: `@internal`, `@hidden`, an override that inherits its contract, generated code, and a comment that is short but true.

## Prove it

Oracle V444: the tool's rule, or the comment beside the signature. Exceptions in [`precedents/documentation.md`](../../../../snippets/precedents/documentation.md). Give the coverage number only with the list of public symbols behind it, and a threshold only with where it is declared. Use the project's own comment style, never one it did not choose. Run tools only in a scratch copy.

**Never write a comment here.** Print a suggestion that says why: what the function promises, assumes and raises. One that repeats the signature is worthless.

## Output

```
packages/x/src/index.ts:14  medium  DD-1  <symbol>: exported, published, no comment. Suggested: <text>
Coverage: <package> <n>/<m> (<baseline and where it is recorded>)
Classes: <each of the 3: found n | looked, none | N/A no public package | NOT-RUN why>
```
