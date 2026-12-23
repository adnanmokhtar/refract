# Rule checks pint does not run by default. Replace the severity words with the ones the routes match on.
parser {
  relaxed = [".*"]
}
rule {
  match {
    kind = "alerting"
  }
  label "severity" {
    severity = "bug"
    value    = "(page|critical|ticket|warning|info|none)"
    required = true
  }
  annotation "summary" {
    severity = "warning"
    required = true
  }
}
rule {
  match {
    kind = "alerting"
    label "severity" {
      value = "(page|critical)"
    }
  }
  annotation "runbook_url" {
    severity = "bug"
    required = true
  }
  for {
    severity = "bug"
    min      = "1m"
    max      = "30m"
  }
}
