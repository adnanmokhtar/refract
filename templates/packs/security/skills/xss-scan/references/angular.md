# xss-scan: Angular

- `bypassSecurityTrust*` over anything but a constant, `nativeElement.innerHTML`, `Renderer2.setProperty(el, 'innerHTML', …)`. `[href]` is sanitised unless bypassed.
- CSP: `autoCsp` in `angular.json`, `ngCspNonce`. CSRF: `HttpClient` copies the cookie to a header (`withNoXsrfProtection` stops it); the server must still check.
- Every value in `environment*.ts` ships.
