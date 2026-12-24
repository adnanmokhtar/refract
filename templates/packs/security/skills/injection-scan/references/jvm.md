# injection-scan: Java and Kotlin

- **SQL.** Splices: `createQuery` / `createNativeQuery` / `JdbcTemplate` / `Statement` with concatenation, MyBatis `${x}`. Binds: `PreparedStatement`, `:named`, MyBatis `#{x}`.
- **Process.** `Runtime.getRuntime().exec("ping " + host)` → `new ProcessBuilder(List.of(...))`.
- **Eval.** SpEL `parseExpression(input).getValue()`, OGNL, MVEL, `ScriptEngine`, `GroovyShell`. SpEL only with `SimpleEvaluationContext.forReadOnlyDataBinding()`.
- **Templates.** Velocity, FreeMarker (`"freemarker.template.utility.Execute"?new()`). A controller returning `"user/" + lang` hands Thymeleaf an expression; so does `__${…}__`.
- **XML.** `DocumentBuilderFactory`, `SAXParserFactory`, `XMLInputFactory`, `TransformerFactory`, `SchemaFactory`, `SAXReader`, `Unmarshaller` are unsafe by default unless the same file hardens them (8c): `setFeature("http://apache.org/xml/features/disallow-doctype-decl", true)`. Xalan and Saxon extension functions run code.
- **LDAP, XPath.** Spring `LdapQueryBuilder`; `XPathVariableResolver`.
- **Deserializers.** `ObjectInputStream.readObject`, `XMLDecoder`, `XStream` with no allow-list, Jackson `activateDefaultTyping` or `@JsonTypeInfo(use = Id.CLASS)`, SnakeYAML before 2.0 → JSON to a concrete DTO, else an `ObjectInputFilter` allow-list.
- **Logs.** Log4j 2 before 2.17.1 runs code from a logged string: a version finding, `deps-audit`.
- **ReDoS.** `Pattern.quote(q)`.
