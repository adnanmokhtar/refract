# injection-scan: .NET

- `FromSqlRaw($"… {x}")` splices; `FromSqlInterpolated($"… {x}")` binds.
- `XmlDocument` and `XmlTextReader` before 4.5.2 resolve entities by default.
- Json.NET `TypeNameHandling` other than `None`, `BinaryFormatter`, `NetDataContractSerializer`, `LosFormatter`, `SoapFormatter` rebuild types.
- ReDoS: `RegexOptions.NonBacktracking` or a match timeout.
