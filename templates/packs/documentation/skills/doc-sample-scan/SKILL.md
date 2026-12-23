---
name: doc-sample-scan
description: "Use to check code samples in docs: do they compile, print what they say, match their source, run in CI; spec examples."
kind: skill
pack: documentation
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: doc-sample-scan

A sample is what readers copy without reading. A finding names the sample's line and why it fails: the export that is missing, the signature it does not fit, the value the code really returns, the source line it no longer equals.

## Run it

`scripts/doc-sample-scan.sh <root>` writes every code fence to a scratch folder with its kind (`candidate`, `doctest`, `fragment`, `excerpt`, `shell`, …), compiles the candidates with the repo's own tools, runs doctests in a scratch copy, compares embedded snippets with their source, and lists the sample checks the repo configured beside the CI steps that could run them. Tools per stack and their traps: `references/runners.md`. An absent tool is `NOT-RUN`; pytest exit 5 means it collected nothing, which is also `NOT-RUN`.

**Without Bash:** read each sample beside the package's entry file. Check every import against the exports, every call against the signature, and work out each stated output from the function's body.

**What claims to run:** a whole program, a sample with an import, a doctest, a sample marked runnable, a "copy and run" step. Not a sample with `...`, a `text` or `diff` fence, a fragment without imports, or one marked to skip.

## Classes

### 1. Does not compile or import (DC-1)
A name the package does not export, a wrong number or shape of arguments, a method or field that is gone, a missing `await` that changes the result. Say whether the fault is the sample's or the machine's: "cannot find module" with nothing installed is `NOT-RUN`. One renamed export in five samples is one finding with five places. High in a published package's README or SDK docs, else medium.

### 2. Stated output wrong (DC-2)
A `>>>` block, an `// Output:` line or a "returns" comment that differs from what the code gives. Follow the rounding, the order and the units by hand. Output that changes by itself (time, random, addresses) is fine when the check patches it. When the doc is the contract, the code may be the wrong side. Medium.

### 3. Embedded snippet diverged (DC-3)
A sample committed as a copy of a source region (`// src/x.ts#L10-L18`, embedme) that no longer equals it, or an include whose file or range is gone. A line range that shifted now shows the wrong lines. Medium.

### 4. The sample check never runs in CI (DC-4)
A doctest flag, a snippet verifier or an embed check is configured, and no CI step on the pull request reaches it. Follow package scripts (`turbo run`, `pnpm -r test`) before deciding: a test command given one folder does not collect the docs. Also `doctest = false`. Prove it by planting a broken sample in a scratch copy and seeing CI's command pass. Medium.

### 5. Spec example wrong or empty (DA-2)
An example that breaks its own schema (type, enum, required field, format), or `"string"`, `0`, `"example"` on a published API. Read every `example` and `examples` in the spec, in components and in responses. The schema itself against the code is backend `http-contract-scan` § 10. Medium.

## Prove it

Oracles V440 to V443 and V432; exceptions in [`precedents/documentation.md`](../../../../snippets/precedents/documentation.md). Never compile, install or cache in the repo, and never run a doc's shell commands here: that is `quickstart-verify`. A high row gets a second look by someone else, or is marked `self-verified`.

## Output

```
packages/x/README.md:22  high  DC-1  <the sample's claim, and the export or signature, path:line>. Also: <other places>. Fix: <change>
Classes: <each of the 5: found n | looked, none | N/A why | NOT-RUN why>
```
