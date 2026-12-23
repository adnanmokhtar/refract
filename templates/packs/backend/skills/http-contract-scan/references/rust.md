# Rust: what the framework does by default

**axum 0.8** takes `/{id}`; the 0.7 form `/:id` panics at boot. An extractor failure answers in plain text (`edge-error-scan` §6).
