---
name: cost-anomaly-detection
description: 'Pattern: Cost Anomaly Detection (declared baseline, per-dimension seasonal detectors, rate-of-change, suppression with expiry)'
kind: ai-pattern
pack: finops
---

# Pattern: Cost Anomaly Detection

> **Hard rule:** An alert needs a stated expectation. Watch each service, not only the total; the slope as well as the level; like weekdays with like. Every alert has a derived limit, a named reader, an action, and proof that it can fire.

**Use it** once a unit cost or a baseline is declared, after a surprise nobody caught, with each new account or environment. **Not** where spend is too small to tell a change from noise: say so.

**Settle first:** the expectation (`/cost-model`) · who reads the alert · daily figures; monthly ones cannot detect anything.

## What to watch

- **Per service and usage type**, account, team, region. One service triples while another falls, and the total looks calm. Pick the groups that carry real money.
- **Level:** today against the same weekday over the last weeks. Catches a jump.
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

**Prove it.** Replay a month with a known jump: would it have fired, and how much earlier than the person who noticed? That lead time is its worth. Every real triage ends by keeping or improving the alert.

## What to look for

Setup: `guardrail-scan` §1 to §4 and §7. Cause of a jump: `spend-anomaly-triage` (UE-4).

- a budget with no expected cost behind it, or a limit with no derivation
- only the total is watched (§4); no slope anywhere; no weekday shape
- the reader is a shared inbox or a topic with no subscription (§3)
- a silence with no end, or older than its event (§7)
- never shown to fire
- a triage that changed no alert
