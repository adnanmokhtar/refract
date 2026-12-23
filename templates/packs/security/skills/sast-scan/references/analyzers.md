# sast-scan: commands per analyzer

```bash
SCAN="$(mktemp -d "${TMPDIR:-/tmp}/sast-scan.XXXXXX")"     # outside the repo
```

## semgrep

Always `p/owasp-top-ten p/secrets`, plus: Node `p/javascript p/typescript p/nodejs` (`p/expressjs` with Express) · React `p/react` · Python `p/python` with `p/django` or `p/flask` · Go `p/golang` · Java `p/java`, Kotlin `p/kotlin` · Ruby `p/ruby p/brakeman` · PHP `p/php p/phpcs-security-audit` · C# `p/csharp`. There is no `p/vue`, `p/angular`, `p/svelte`, `p/nuxt`, `p/rails`, `p/laravel`; `p/nestjs`, `p/nextjs`, `p/fastapi` hold almost nothing, so guards and pipes are read by hand.

```bash
EXCL=(--exclude node_modules --exclude vendor --exclude dist --exclude build --exclude .next --exclude target --exclude coverage --exclude '*.min.js' --exclude fixtures --exclude testdata)
semgrep scan --metrics=off --config p/owasp-top-ten --config p/secrets <more --config> "${EXCL[@]}" --json-output="$SCAN/semgrep.json" > "$SCAN/semgrep.txt"; echo "exit=$?"
semgrep scan --metrics=off --disable-nosem <same flags> --json-output="$SCAN/semgrep-nosem.json" > /dev/null   # the difference is what nosemgrep hides
jq '(.paths.scanned | length), (.errors | length)' "$SCAN/semgrep.json"
jq -r '.results[] | "\(.path):\(.start.line)  \(.check_id | split(".") | last)  \(.extra.severity)"' "$SCAN/semgrep.json"
```

- Exit 0 also **with** findings. Exit 7: one ruleset name does not exist and the **whole** scan stopped. Exit 2: `--config auto` with metrics off.
- Read `errors[]`: a production file with a parse error was partly not scanned. Say so.
- A project's `.semgrepignore` replaces the default ignore list.

## ESLint (JavaScript, TypeScript)

The project's config loads both plugins: `npx --no eslint -f json -o "$SCAN/eslint.json" .`. Otherwise a toolchain the user installed once in `${REFRACT_SAST_LINT:-~/.cache/refract/sast-lint}`; absent: `NOT-INSTALLED (mkdir -p <dir> && cd <dir> && npm i eslint@9 eslint-plugin-security eslint-plugin-no-unsanitized typescript-eslint typescript)`.

```bash
T="${REFRACT_SAST_LINT:-$HOME/.cache/refract/sast-lint}"; E="$SCAN/eslint"; mkdir -p "$E"; ln -s "$T/node_modules" "$E/node_modules"
cat > "$E/eslint.security.mjs" <<'EOF'
import security from 'eslint-plugin-security';
import nounsanitized from 'eslint-plugin-no-unsanitized';
import tseslint from 'typescript-eslint';
export default [
  { ignores: ['**/node_modules/**', '**/vendor/**', '**/dist/**', '**/build/**', '**/.next/**', '**/coverage/**', '**/*.min.js'] },
  { files: ['**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}'], languageOptions: { parser: tseslint.parser, parserOptions: { ecmaFeatures: { jsx: true } } } },
  security.configs.recommended,
  nounsanitized.configs.recommended,
];
EOF
"$E/node_modules/.bin/eslint" --no-config-lookup -c "$E/eslint.security.mjs" --report-unused-disable-directives-severity off -f json -o "$SCAN/eslint.json" .
jq 'length' "$SCAN/eslint.json"      # files linted: compare with the number of source files
jq -r '.[] | .filePath as $f | .suppressedMessages[] | "\($f):\(.line)  \(.ruleId)  reason=\(.suppressions[0].justification)"' "$SCAN/eslint.json"
```

- ESLint 9 lints only `.js`, `.mjs`, `.cjs` unless `files` names the TypeScript endings: a repo can "pass" with none linted.
- Security rules are warnings, so exit 0 is not clean. "Definition for rule … not found" is not a hit. Do not use `--no-inline-config`: it hides the suppressed list.

## The rest

```bash
bandit -r . -x ./node_modules,./vendor,./.venv,./venv,./build,./dist,./tests -f json -o "$SCAN/bandit.json" -q      # again with --ignore-nosec
ruff check --select S --output-format json --exit-zero . > "$SCAN/ruff-s.json"                                        # again with --ignore-noqa
gosec -fmt=json -out="$SCAN/gosec.json" -exclude-dir=vendor -exclude-dir=testdata -show-ignored ./...
mvn -q -DskipTests compile spotbugs:spotbugs        # or ./gradlew spotbugsMain, when the build has the plugin with FindSecBugs
brakeman -q --no-pager -f json -o "$SCAN/brakeman.json" --show-ignored .
vendor/bin/psalm --taint-analysis --no-cache --report="$SCAN/psalm.sarif"
dotnet build --no-incremental -p:AnalysisModeSecurity=All -p:TreatWarningsAsErrors=false -nologo 2>&1 | tee "$SCAN/dotnet-build.txt"
```

- **bandit, gosec, brakeman** exit 1 when they find something. bandit ignores `# noqa`; ruff ignores `# nosec`: list both.
- **gosec:** `.Stats.files` must be above 0; a package under `"Golang errors"` was not scanned. Standalone gosec ignores `//nolint:gosec`.
- **FindSecBugs** reads compiled classes: compile first, a failed build is `SKIPPED (errored)`. It exits 0 with bugs found.
- **Psalm** needs `psalm.xml`; making one edits the project, so print the command and stop. Without `psalm/plugin-laravel` it misses flows through facades.
- **.NET:** without `--no-incremental` nothing runs. Read `CA2100`, `CA3xxx`, `CA5xxx`.
- **Local image instead of a binary:** `docker run --pull=never --rm -v "$PWD:/src:ro" -w /src <semgrep/semgrep | securego/gosec> …`, brakeman mounts at `/code`. A mount Docker does not share is empty: check the file count.
- Install lines: `brew install semgrep gosec` · `pipx install bandit` · `gem install --user-install brakeman`.
- Tools disagree. Run every lane the stack has.
