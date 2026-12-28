# Code-quality pack: what it assumes about the stack

A type checker, a linter and a formatter run in CI at error level, a test runner with a coverage tool (the proofs are tests that fail first), and, where the stack has one, a reachability tool and a clone tool. Without them the pack still runs and says which part was `not run`. Examples use `<ext>` and short pseudocode: your project's own names are in `_extracted-idioms.md`, its commands in `ai/stack.md` § Scripts.

**The tools per stack**, with rule ids and traps: `skills/<detector>/references/<ts|python|go|jvm|dotnet|ruby|php|rust>.md`; clones: `skills/duplication-scan/references/clone-tools.md`; import graph and complexity: `skills/architectural-diagnosis/references/graph-tools.md`. They list what exists, not what a project must adopt. A rule at **error in CI** owns its class (`precedents/code-quality.md` § 2). A tool that errors is `blocked`, never quiet.

**The warning trap.** An installed tool is a control only when CI fails on it. A recommended set without `--max-warnings 0` (`-Werror`, `-warnaserror`, `-D warnings`) looks clean while correctness rules warn and ship. Measured cases: Error Prone, detekt without type resolution, ESLint's unused-directive report, plain typescript-eslint `recommended`, which has no type-aware rule (`precedents/code-quality.md` § 76, § 81, § 82). `suppression-scan` §3 reports them.
