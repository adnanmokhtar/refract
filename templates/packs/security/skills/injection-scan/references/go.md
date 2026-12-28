# injection-scan: Go

- GORM `.Where`, `.Order`, `.Raw` splice what is concatenated into them.
- `text/template` with a user's template, or for HTML.
- **Not faults here:** `encoding/xml` resolves no external entities; `encoding/json` and `gob` build no arbitrary types; `regexp` runs in linear time; `net/http` rejects CR/LF in headers.
