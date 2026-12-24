# Retrieval: finding the line you need

Two scripts, standard Python only, no network:

| Question | Script |
|---|---|
| Where is the thing I need? | `scripts/pack-search.py` |
| I am about to change this file. What depends on it? | `scripts/build-graph.py` |

Both answer with addresses. Open the file before you act on one: a row is a pointer, not the answer.

After `sync-to-global.sh` the same scripts are at `~/.claude/scripts/`.

---

## Search the packs

```bash
python3 scripts/pack-search.py "webhook signature verification replay"
python3 scripts/pack-search.py "guest checkout cart" --domain=ecommerce
python3 scripts/pack-search.py "contrast" --kind=rule-directive --top=6 --format=paths
```

| Flag | Effect |
|---|---|
| `--pack=<key>[,<key>]` | only these packs |
| `--domain=<key>[,<key>]` | only these technical signals (`payment`, `webhook`) or business domains (`ecommerce`, `lms`) |
| `--owner=<key>[,<key>]` | any owner, whatever its kind |
| `--kind=<kind>[,<kind>]` | `rule-directive`, `command`, `agent`, `skill`, `closure-verb`, … |
| `--scope=<scope>` | `pack`, `domain`, `business-domain`, `registry`, `core` |
| `--stack=<name>` | raises the rows of one stack; hides nothing |
| `--limit=N`, `--top=N` | default 8, at most 25 |
| `--format=text\|json\|paths` | `paths` prints bare `path:line`; `--json` is short for `--format=json` |
| `--kinds` | what is in the index, with live counts |
| `--catalog=pack\|memory` | the packs (default) or a project's memory (below) |
| `--rebuild`, `--no-cache`, `--cache=<path>` | the cache |
| `--check` | checks the index itself; exit 1 on a fault |

Name a `--pack` or `--domain` when you know it. Without one, a business question often lands in a neighbouring domain that uses the same words.

### What is indexed

| Kind | Source |
|---|---|
| `rule-directive` | the bullets under Must, Must not, Should, Never and checklist headings in pack and domain rules |
| `domain-checklist` | the `- [ ]` lines of the business domains |
| `command`, `agent`, `skill`, `rule`, `ai-pattern`, `pattern`, `reference` | the description at the top of each file |
| `topic-*` | the blocks in each pack's `_topics.md` |
| `stack-subst` | the tables in each pack's `STACK.md` |
| `closure-verb` | the numbered `### <n>. <kebab-case>` headings |
| `catalog-row` | the `_registry.md` tables |
| `trigger` | `templates/packs/_trigger-vocabulary.md` |

The test for a row: does it still mean the same when read alone and out of order? If not, only the file is listed. So these are left out on purpose: `_examples/`, the text of agents and commands, ordered steps, the two discipline catalogues and the changelogs. Also not indexed: `templates/repo-baseline/`, `templates/workspace-baseline/`, `templates/phases/`, `templates/governance/` and the tool adapters.

### How it works

`gen-pack-catalog.py` reads the files into rows, and the search ranks them by the words they share with your question (BM25). A name counts more than a description. The index is a cache in `tmp/pack-search/`, never committed: any change to a source file rebuilds it.

```bash
python3 scripts/gen-pack-catalog.py --stats    # counts per kind; writes nothing
python3 scripts/gen-pack-catalog.py --check    # same result twice, every pointer resolves
```

---

## Project memory (`--catalog=memory`)

The same search over a project's `ai/` folder: what `/learn-from-task` and the knowledge commands wrote down. `/recall <query>` is the way to use it.

```bash
python3 ~/.claude/scripts/pack-search.py "<query>" --catalog=memory --repo-root=<project>
python3 ~/.claude/scripts/gen-memory-catalog.py --repo-root=<project> --stats
```

| Kind | Source |
|---|---|
| `memory-learning`, `-pattern`, `-correction`, `-decision`, `-drift`, `-interaction` | each dated entry in `ai/dynamic/` |
| `memory-note` | any other file there |
| `memory-failure` | the entries of `ai/failures/_index.md` |
| `memory-adr` | one row per decision in `ai/decisions/` |
| `memory-pattern`, `memory-runbook` | one row per file |
| `memory-convention` | the must, never and always lines of `ai/conventions.md` |
| `memory-archived` | `ai/audits/`, so an archived note can still be found |
| `memory-session` | the heading of each session-log entry, never its content |

Left out: `ai/dynamic/changelog.md`, the review queue, code blocks, templates with unfilled `<placeholders>`, and session transcripts.

- **One project only.** Nothing is searched across projects.
- **It finds; it does not capture.** An empty memory gives an empty answer. `/learn-from-task` fills it.
- **By itself:** `touch .claude/.recall` turns on the `recall-inject.sh` hook, which adds the three best rows to each prompt. Its score floor (`CLAUDE_RECALL_MIN_SCORE`, 5.0) was chosen on one project; tune it for yours.
- **Speed**, measured on 2026-08-20 on three projects of 106 to 294 rows: 30–50 ms with the cache, 70 ms without. Measure again before you quote it.
- **Nobody has measured that recall improves the work.** `/eval` with and without the hook would show it.

---

## What depends on this file (`build-graph.py`)

```bash
# In this repo
python3 scripts/build-graph.py --who-breaks templates/capabilities.md
python3 scripts/build-graph.py --neighbors commands/setup-project.md
python3 scripts/build-graph.py --path <from> <to>
python3 scripts/build-graph.py --central --limit=15
python3 scripts/build-graph.py --stats

# In your project
python3 ~/.claude/scripts/build-graph.py --corpus=project --repo=. --who-breaks <path>
```

**An empty answer means no edge was found. It never means "safe to change".**

- **In this repo** the edges come from two checks that already prove them: `lint-import-edges.sh` (`imported-by:` lines) and `lint-phase-dag.sh` (what one phase hands the next). A file that declares nothing has no edges.
- **In your project** they come from the import statements, read by `rank-source-files.py`: TypeScript and JavaScript, Vue, Svelte, Python and Dart. It follows `tsconfig.json` and `jsconfig.json` paths, the module map in a `package.json` Jest block, and workspace packages.
- **It cannot see** a path built at run time, a dependency-injection container, another language, or an alias written in a Vite, webpack or Rollup config. Those configs are named in the output as `NOT READ`.
- The graph is a cache too, rebuilt when any file it read changes.

---

## Limits

1. It matches words, not meaning. A small list of synonyms helps (`a11y` and accessibility); if nothing comes back, try other words.
2. It cannot quote a file's text. At best it finds the file.
3. It does not change what a command loads. [`import-tiers.md`](../templates/import-tiers.md) decides what is always in front of the agent; search is for the rest.

## Changing the scripts

`bash scripts/test-pack-search.sh` and `bash scripts/test-build-graph.sh` test them, in CI too. A new kind of row needs a line in the table above, a minimum count in the first test and a new `INDEX_FORMAT` in `pack-search.py`. The memory index has no fixture here: run `gen-memory-catalog.py --check` on a real project.
