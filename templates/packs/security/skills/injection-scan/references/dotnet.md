# injection-scan: .NET

- **SQL.** Splices: `FromSqlRaw($"… {x}")`, `ExecuteSqlRaw`, `new SqlCommand("…" + x)`, `CommandText = $"…"`. Binds: `FromSqlInterpolated($"… {x}")`, `SqlParameter`.
- **Process.** `Process.Start("cmd.exe", "/c …")` → `ProcessStartInfo.ArgumentList`.
- **XML.** `DtdProcessing.Parse`, `XmlResolver = new …`; `XmlDocument` and `XmlTextReader` before 4.5.2 are unsafe by default → `DtdProcessing.Prohibit`, `XmlResolver = null`.
- **Deserializers.** `BinaryFormatter`, `NetDataContractSerializer`, `LosFormatter`, `SoapFormatter`, Json.NET `TypeNameHandling` other than `None` → `System.Text.Json` to concrete types.
- **ReDoS.** `RegexOptions.NonBacktracking` or a match timeout.
