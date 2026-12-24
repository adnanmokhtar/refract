# Go: what the validator lets through

**encoding/json.** Unknown fields are ignored without `DisallowUnknownFields`: ask every decoder. Keys match in any case; the last duplicate wins; a missing number is 0, so "absent" and "zero" look the same without a pointer field; `19.99` into an int is an error; a `Decoder` ignores what follows the first value. Decoding alone runs no rules: is `validate.Struct` called after it?
**gin.** `binding:"required"` refuses 0 and false: use a pointer. A slice of structs needs `dive`. **echo.** `c.Bind` lets a body `id` replace the path `id`, and runs no validator until `c.Validate`.
**Settings.** `os.Getenv("X") != ""` is true for `"false"`; `strconv.Atoi` with the error dropped gives 0.
