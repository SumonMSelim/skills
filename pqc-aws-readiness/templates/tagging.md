# Tagging scheme

Two tags on each resource. Tag the thing the team created (the load balancer, not the listener);
pqscope gives each listener its load balancer's tags when the listener has none.

| Tag | Example | Meaning |
|---|---|---|
| `pqc:shelf-life` | `10` | Years the data this resource protects must stay secret. Whole number. |
| `pqc:owner` | `payments` | The team that owns the fix. A team, never a person. |

Tag keys are case sensitive. Never put personal or confidential data in tags.

## Choosing a shelf life

Pick the largest that applies, and write down who decided:

| Anchor | Example |
|---|---|
| A legal or contract duty to keep data confidential | Health, financial or HR records |
| How long the data stays useful to an attacker | Credentials, keys, M&A plans, source code |
| How long the system keeps the data | Archives, backups, data lakes |
| Nothing above applies | Public content, short-lived metrics: 0 to 2 |

No tag means unknown, and unknown ranks as P1 until the owner sets it.

## Terraform

    resource "aws_lb" "portal" {
      # ...
      tags = { "pqc:shelf-life" = "10", "pqc:owner" = "web-platform" }
    }

Tag policies do not evaluate untagged resources, and the Config `required-tags` rule does not
cover KMS keys, CloudFront or Transfer Family. The count of items "without shelf life" in
`pqscope prioritize` is the enforcement.
