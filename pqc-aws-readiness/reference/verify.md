# Verify

## What "ready" means

- **Front door** (listener, API Gateway, Transfer server): policy on the PQ list, a probe
  negotiates hybrid ML-KEM, and a classical-only client still connects.
- **Client** (our code calling AWS): CloudTrail shows ML-KEM for its calls, for 30 days in a row
  for calls to KMS, Secrets Manager and ACM.
- **Key or signature**: an approved algorithm (ML-DSA-65, ML-DSA-87), or an accepted exception in
  the register with owner, reason and review date.
- **Program**: every account in the inventory, rebuilt at least weekly; every item has an owner and
  a shelf life; CI blocks new classical TLS policies.

## Checks

| Check | Looks at | Catches drift |
|---|---|---|
| Checkov in CI | policy names in Terraform | before merge |
| AWS Config rules, PQ-only lists | the setting on the resource | about 2 minutes (lab) |
| `pqscope probe` | the real handshake | every rollout, then daily |
| CloudTrail + Athena | our own clients to AWS | monthly |
| `pqscope scorecard` | progress and regressions | monthly |

Not proof: Security Hub ELB.17 and APIGateway.11 (they pass classical TLS 1.3 policies).

## AWS Config

`scripts/pqc-config-rules.sh` (dry-run) prints three rules; `--apply` creates them; `--delete`
removes them. It reads the PQ load balancer and Transfer Family policies from the live API in the
current region. It needs a configuration recorder that records
`AWS::ElasticLoadBalancingV2::Listener`, `AWS::ApiGateway::DomainName` and `AWS::Transfer::Server`.
Alert on non-compliance with an EventBridge rule on "Config Rules Compliance Change". Config checks
the setting: a domain reads compliant while its policy change is still rolling out. The ELB rule
is not offered in every region; check its page.

## Checkov (CI)

The pqscope repo ships custom policies in `policies/checkov/` for `aws_lb_listener`,
`aws_transfer_server` and `aws_api_gateway_domain_name`:

    checkov -d . --external-checks-dir policies/checkov

An HTTPS or TLS listener without `ssl_policy` fails (the default is classical). HTTP and TCP
listeners pass.

## Handshake

    scripts/pqscope.sh probe portal.example.com api.example.com:443

Exits 1 if any target did not negotiate PQ or if the classical client failed. Run it from where
real clients are: the internet, the corporate proxy, the partner VPN.

## Our clients (Athena on the organization trail)

Add `keyexchange:STRING` to `tlsdetails` in the
[documented CloudTrail table](https://docs.aws.amazon.com/athena/latest/ug/create-cloudtrail-table-partition-projection.html):

    tlsdetails STRUCT<tlsversion:STRING, ciphersuite:STRING, clientprovidedhostheader:STRING, keyexchange:STRING>

Monthly share:

    SELECT substr("timestamp", 1, 7) AS month,
           count(*) AS calls,
           count_if(strpos(tlsdetails.keyexchange, 'MLKEM') > 0) AS pq_calls,
           round(100.0 * count_if(strpos(tlsdetails.keyexchange, 'MLKEM') > 0) / count(*), 1) AS pq_percent
    FROM cloudtrail_logs_pp
    WHERE "timestamp" >= '2026/12/01'
      AND tlsdetails.keyexchange IS NOT NULL
    GROUP BY 1
    ORDER BY 1

Who is still classical:

    SELECT useridentity.arn AS caller,
           regexp_extract(useragent, '^[^ ]+') AS client,
           tlsdetails.keyexchange AS key_exchange,
           count(*) AS calls
    FROM cloudtrail_logs_pp
    WHERE "timestamp" >= '2026/12/01'
      AND tlsdetails.keyexchange IS NOT NULL
      AND strpos(tlsdetails.keyexchange, 'MLKEM') = 0
    GROUP BY 1, 2, 3
    ORDER BY calls DESC
    LIMIT 20

Calls AWS makes on our behalf have no `tlsDetails` and drop out. A new trail does not log at once.

## Scorecard

    scripts/pqscope.sh scorecard -in /out/this-month.cbom.json -prev /out/last-month.cbom.json

Markdown table: PQ share overall and per tier, open items with owner and shelf life, and what was
fixed, new or regressed. Exits 1 on any regression. Wrap it with `templates/monthly-update.md`.
