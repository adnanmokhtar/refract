# Go: what answers when nothing handles the error

**net/http.** No recovery in the plain mux: a panic closes the connection with no answer, so ask which wrapper recovers. `http.Error`, `w.WriteHeader` or a write does not stop the handler: is there a `return` after each? A plain mux has no shared error shape: each `http.Error` is `text/plain`.
**gin.** `New()` has no recovery, `Default()` has. `c.Bind`, `BindJSON`, `BindQuery`, `BindUri` write a plain 400 and abort before you can answer; the `ShouldBind…` forms do not. `c.JSON` and `c.AbortWithStatusJSON` do not return either.
**echo.** A plain error is a 500 `{"message":"Internal Server Error"}`; `HTTPErrorHandler` replaces it; recovery is a middleware you add. **chi.** `middleware.Recoverer` is added by hand. **fiber.** The same with `recover.New()`.
**GORM.** `ErrRecordNotFound`; `ErrDuplicatedKey` only with `TranslateError: true`. `sql.ErrNoRows`, pgx `ErrNoRows`: compared with `errors.Is`, since `==` fails on a wrapped error.
