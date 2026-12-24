# mutation-probe: Java and Kotlin

## JVM

- **Tool:** PIT `pitest-maven` 1.30.0 + `pitest-junit5-plugin` 1.2.3
- **Diff-scoped run:** `mvn test-compile org.pitest:pitest-maven:mutationCoverage -DtargetClasses='<changed FQCN>*' -Dmutators=STRONGER -DoutputFormats=XML,HTML -DtimestampedReports=false`
- **Survivor in the report:** `target/pit-reports/mutations.xml` → `status='SURVIVED'` (filter to changed lines: the command below)
- **Trap:** **`scmMutationCoverage` was removed in 1.18.0** (`Could not find goal 'scmMutationCoverage'`); line-level git scoping is Arcmutate `+GIT` (commercial)

## Run it on the scope

`$W` is the folder the scope script printed, `$BASE` the merge base. PIT; changed classes (inner classes via the trailing *), then survivors on changed lines only

```bash
mvn test-compile org.pitest:pitest-maven:mutationCoverage -DtargetClasses="$(awk -F: '$1 ~ /src\/main\/(java|kotlin)\/.*\.(java|kt)$/ { c = $1; sub(/.*src\/main\/(java|kotlin)\//, "", c); sub(/\.(java|kt)$/, "", c); gsub("/", ".", c); print c "*" }' "$W/lines" | sort -u | paste -sd, -)" -Dmutators=STRONGER -DoutputFormats=XML,HTML -DtimestampedReports=false
python3 -c '
import sys, xml.etree.ElementTree as ET
ch = {tuple(l.rsplit(":", 1)) for l in open(sys.argv[2]).read().split()}
for m in ET.parse(sys.argv[1]).getroot():
    f = m.findtext("mutatedClass").rsplit(".", 1)[0].replace(".", "/") + "/" + m.findtext("sourceFile"); n = m.findtext("lineNumber")
    if m.get("status") in ("SURVIVED", "NO_COVERAGE") and any(p.endswith(f) and l == n for p, l in ch):
        print(m.get("status"), f"{f}:{n}", m.findtext("mutator").rsplit(".", 1)[-1], "-", m.findtext("description"))' target/pit-reports/mutations.xml "$W/lines"
```
