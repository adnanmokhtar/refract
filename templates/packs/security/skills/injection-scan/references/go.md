# injection-scan: Go

- **SQL.** Splices: `db.Query(fmt.Sprintf("… %s", id))`, GORM `.Where`, `.Order`, `.Raw` with concatenation. Binds: `db.Query("… $1", id)`.
- **Process.** `exec.Command("sh", "-c", "ls "+dir)` → `exec.Command("/usr/bin/ping", "-c", "1", host)`, then check a leading `-`.
- **Templates.** `text/template` `.Parse(user)`.
- **Not faults here.** `encoding/xml` resolves no external entities; `encoding/json` and `gob` build no arbitrary types; `regexp` runs in linear time; `net/http` rejects CR/LF in headers.
