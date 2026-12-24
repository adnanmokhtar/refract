# Go: what the framework does by default

**net/http 1.22+.** `"POST /orders/{id}"` answers 405 with `Allow` for another method; a pattern with no method matches every method; `GODEBUG=httpmuxgo121=1` removes both.
**Answers.** `Location` is set by hand before `WriteHeader(201)`; a header set after it is lost. `json.NewDecoder(r.Body)` reads any content type: is a wrong one refused with 415? A `nil` slice or pointer is a 200 `null`. SQL with `LIMIT` needs an `ORDER BY` that ends in a unique column.
**Outbound.** A `resp.Body` that is not closed on every path leaks the connection; the early return on an error status is the usual miss. `io.Copy(io.Discard, resp.Body)` before close lets the connection be reused. The client follows a 302 on POST as a GET; `CheckRedirect` returning `http.ErrUseLastResponse` clears it.
**After `http.Error`** the handler keeps running: a missing `return` belongs to `edge-error-scan` §5.
