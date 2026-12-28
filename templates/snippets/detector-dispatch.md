---
purpose: How a whole-repo audit command decides a detector is installed, loads it, and runs it with or without a shell. One rule for both install shapes (copied into `.claude/skills/`, or loaded as a plugin).
imported-by: every pack's whole-repo audit command (Phase 2 dispatch).
---

# Detector dispatch — load the detector, then run it or read it

A pack is **copied** (`.claude/skills/<name>/SKILL.md`) or **loaded as a plugin** (listed as `<plugin>:<name>`, e.g. `refract-database:transaction-scan`, in the plugin's own directory). Both are
installed.

1. **Installed** = the Skill tool lists the skill, bare or namespaced, **or** `.claude/skills/<name>/SKILL.md` exists. Only when both fail is it `not run (not installed)`. A shell probe of
   `.claude/skills/` that prints `absent` settles nothing on its own.
2. **Load each in-scope detector, and no other,** with the Skill tool: its signal is present (the command's dispatch table), or the run is whole-repo and its surface exists. A detector whose surface is
   absent is `N/A (<reason>)`.
3. **With a shell**, run its pre-flight and scripts against the skill's **base directory**, which the Skill tool prints on load: a line written `.claude/skills/<name>/scripts/x` means
   `<base directory>/scripts/x`. A sub-agent handed a detector gets the skill name and that base directory, never the bare path.
4. **Without a shell**, apply the loaded detector by hand: its *Read the code* questions and BAD/GOOD blocks on every in-scope file, its finding condition and severity rule unchanged. Its ledger row reads
   `checked (manual)` and names the scripts that did not run, never `not installed` or `not run`.

Ledger states: `checked` (scripts ran) · `checked (manual)` (loaded, applied by hand) ·
`N/A (<reason>)` (surface absent) · `not run (not installed)` (rule 1 failed both ways).
