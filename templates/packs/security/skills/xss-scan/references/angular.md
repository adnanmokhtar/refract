# xss-scan: Angular

- **Raw sinks.** `bypassSecurityTrust{Html,Url,ResourceUrl,Script,Style}` over anything but a constant, `nativeElement.innerHTML`, `Renderer2.setProperty(el, 'innerHTML', …)`. Fix: drop the bypass, `DomSanitizer` does the rest. `[href]` is sanitised unless bypassed.
- **CSP.** `autoCsp` in `angular.json`, `ngCspNonce`.
- **CSRF.** `HttpClient` copies the cookie to a header (`withNoXsrfProtection` stops it); the server must still check.
- **Bundle.** Every value in `environment*.ts`. **Maps.** Production `"sourceMap": true`.
