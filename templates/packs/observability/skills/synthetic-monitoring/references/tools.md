# Where each probe tool keeps its target and its locations

Read the row of the tool you found. A location field that is absent means the tool's default.

| Tool | Probe config | Locations |
|---|---|---|
| k6 | a script importing `k6/http` or `k6/browser`, plus what schedules it | wherever the scheduler runs: a CI cron is one location |
| Checkly | `checkly.config.ts`, `new ApiCheck` / `BrowserCheck` / `MultiStepCheck` | `locations` on the config or the check |
| blackbox exporter | a job with `metrics_path: /probe`, or `kind: Probe` | one exporter in the cluster is one location, and it is inside |
| Grafana synthetic monitoring | `grafana_synthetic_monitoring_check` | `probes` (required) |
| Datadog | `datadog_synthetics_test` | `locations` (required) |
| New Relic | `newrelic_synthetics_*` | `locations_public`, `locations_private` |
| CloudWatch | `aws_synthetics_canary`, `new synthetics.Canary(` | one region per canary |
| GCP uptime | `google_monitoring_uptime_check_config` | `selected_regions`; absent means every region |
| Azure | `azurerm_application_insights_standard_web_test` | `geo_locations` |
| Uptime pingers | `uptimerobot_monitor`, `pingdom_check`, `betteruptime_monitor` | the vendor's; status only, never a journey |
| Scheduled runner | a cron workflow running `playwright test`, `k6 run`, `checkly test` | the CI runner's region |
