# Ruby and PHP loggers

Rails `log_tags` stamps the request id; RuboCop `Rails/Output` finds stdout. Monolog and PSR-3 keep the stack only through
`['exception' => $e]`; `getMessage()` alone loses it.
