# injection-scan: Java and Kotlin

- MyBatis `${x}` splices, `#{x}` binds.
- SpEL is safe only with `SimpleEvaluationContext.forReadOnlyDataBinding()`.
- A controller returning `"user/" + lang` hands Thymeleaf an expression; so does `__${…}__`.
- **XML factories are unsafe by default** unless the same file hardens them (8c): `setFeature("http://apache.org/xml/features/disallow-doctype-decl", true)`. Xalan and Saxon extension functions run code.
- **Deserializers.** `XMLDecoder`, `XStream` with no allow-list, Jackson `activateDefaultTyping` or `@JsonTypeInfo(use = Id.CLASS)`, SnakeYAML before 2.0. Fix: JSON to a concrete DTO, else an `ObjectInputFilter` allow-list.
- Log4j 2 before 2.17.1 runs code from a logged string: a version finding, `deps-audit`.
