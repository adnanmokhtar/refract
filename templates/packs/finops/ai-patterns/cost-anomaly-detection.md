---
name: cost-anomaly-detection
description: 'How to set a cost alert that fires early and is read: per service, on level and slope, with a derived limit and a live reader. For after a surprise nobody caught, or a new account.'
kind: ai-pattern
pack: finops
---

# Pattern: Cost Anomaly Detection

> **Hard rule:** An alert needs a stated expectation. Watch each service, not only the total; the slope as well as the level; like weekdays with like. Every alert has a derived limit, a named reader, an action, and proof that it can fire.

Not where spend is too small to tell a change from noise: say so. Monthly figures cannot detect anything; use daily.

- **Per service and usage type**, account, team, region: one service triples while another falls, and the total looks calm.
- **Slope:** 4 % a week, no day stands out, double in a quarter. Most cost trouble looks like this, and almost nobody alerts on it.
- **Season:** with no weekday shape it fires every Monday until someone mutes it.

```hcl
resource "aws_ce_anomaly_monitor" "by_service" {
  name              = "by-service"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}
resource "aws_ce_anomaly_subscription" "owner" {
  name             = "owner"
  frequency        = "IMMEDIATE"                      # SNS only
  monitor_arn_list = [aws_ce_anomaly_monitor.by_service.arn]
  subscriber {
    type    = "SNS"
    address = aws_sns_topic.team_alerts.arn           # the team's route; its policy lets costalerts.amazonaws.com publish
  }
  threshold_expression {
    dimension {
      key           = "ANOMALY_TOTAL_IMPACT_PERCENTAGE"
      match_options = ["GREATER_THAN_OR_EQUAL"]
      values        = ["30"]                          # 28 days: normal swing 18 %
    }
  }
}
```

**The limit is derived:** the window, the statistic and the margin stand beside it, or the declared cost per unit. **The action is real:** investigate, approve or slow down; "be aware" is noise. **The route exists already:** a second paging path halves the chance anyone looks.

**Known events** (a backfill, a load test, a launch) are marked with an end date. Never widen the limit for them. A silence with no end is a deleted alert.

**Prove it.** Replay a month with a known jump: would it have fired, and how much earlier than the person who noticed? Every real triage ends by keeping or improving the alert.

Setup checked by `guardrail-scan` §1 to §4 and §7; the cause of a jump by `spend-anomaly-triage` (UE-4).
