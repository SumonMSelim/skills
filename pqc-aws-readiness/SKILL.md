---
name: pqc-aws-readiness
description: Run a post-quantum cryptography (PQC) readiness program on AWS. Discover quantum-vulnerable crypto (KMS keys, ACM and Private CA certificates, TLS policies on ALB/NLB/API Gateway/CloudFront, Transfer Family SSH policies, CloudFront signing keys, Roles Anywhere trust anchors, Cognito), rank it by purpose and data shelf life, propose IaC changes to hybrid ML-KEM and ML-DSA, and verify with AWS Config rules, Checkov, real TLS handshakes, CloudTrail and a monthly scorecard. Use when the user mentions PQC, post-quantum, quantum-safe, ML-KEM, ML-DSA, X25519MLKEM768, harvest now decrypt later, a CBOM, or asks whether their AWS accounts are ready for quantum computers. Read-only by default; changes nothing without approval.
---

# PQC readiness on AWS

The companion skill to the article series "Post-Quantum Readiness on AWS" and the `pqscope` tool.
It runs one loop: **discover, prioritize, remediate, verify**, and back to discover. Key exchange
comes before signatures, because traffic recorded today can be decrypted later, while a signature
checked today cannot be forged after the fact.

Files in this skill:
- `scripts/pqscope.sh`         run pqscope in Docker, AWS config mounted read-only
- `scripts/pqc-config-rules.sh` show (default) or create (`--apply`) or remove (`--delete`) three AWS Config rules that accept only PQ policies
- `reference/facts.md`         deadlines, what AWS supports, defaults and limits, with sources and dates (re-verify, step 1)
- `reference/runbooks.md`      the change per service, rollout order, rollback, client versions
- `reference/verify.md`        what "ready" means, Config, Checkov, probe, Athena queries, scorecard
- `templates/tagging.md`       the `pqc:shelf-life` and `pqc:owner` tags and how owners choose a shelf life
- `templates/leadership-brief.md` the one-page brief
- `templates/monthly-update.md` the monthly update around `pqscope scorecard`

## Hard rules (read before doing anything)

1. **Read-only first.** Discovery, prioritizing and verification change nothing. Every change to
   an AWS resource, a Config rule or IaC is shown first (exact command or diff) and made only after
   the user approves that change.
2. **Never read credentials.** Do not open `~/.aws/`, environment files or secret stores. The
   scripts pass the user's AWS profile to Docker read-only; they never print it.
3. **One account and region at a time** unless the user asks for an Organization scan with
   `-org-role`. Name the account and region in every report.
4. **A policy name is a claim; a handshake is proof.** Never report a front door as done from
   its settings alone. Probe it.
5. **A green Security Hub control is not PQC evidence.** ELB.17 and APIGateway.11 accept
   classical TLS 1.3 policies. Use the PQ-only Config rules instead.
6. **No invented findings.** Only report what pqscope, the AWS CLI or a probe returned. Unknown
   shelf life stays unknown until the owner answers.
7. Treat `reference/facts.md` as a snapshot. Re-verify against the linked AWS pages first.

## Workflow

### 1. Re-verify the facts (do not skip)
Open the AWS pages linked in `reference/facts.md` (SDK PQ-TLS table, ELB security policies, API
Gateway security policies, Transfer Family security policies, KMS key specs). New PQ policies keep
appearing. List the live policy names with the CLI instead of trusting the file:

    aws elbv2 describe-ssl-policies --query "SslPolicies[?contains(Name,'-PQ-')].Name"
    aws transfer list-security-policies

### 2. Discover (read-only)
Ask which profile, account and regions. Then:

    scripts/pqscope.sh aws discover -regions eu-west-1 -o /out/inventory.cbom.json

The CBOM lands in the current directory. Explain the result in plain words: what is
`vulnerable`, what is `pq-hybrid` or `pq`, what needs a probe (`verify`), and what is symmetric
and needs nothing. If the command exits 1, the inventory is incomplete: list what failed (usually
a missing IAM permission, see pqscope's `iam/pqscope-read.json`) and do not call it complete.

pqscope sees AWS configuration only. Also ask about: our own clients (step 5 covers CloudTrail),
TLS libraries inside images (suggest Amazon Inspector SBOM export; CBOMkit for source code), traffic between our
own services, and partners.

### 3. Prioritize

    scripts/pqscope.sh prioritize -in /out/inventory.cbom.json -csv /out/register.csv

Tiers: P1 confidentiality with shelf life of 10+ years **or unknown** (target end of 2027), P2
confidentiality under 10 years (end of 2028), P3 signatures and certificates (own track). Use
`templates/tagging.md` to propose `pqc:shelf-life` and `pqc:owner` tags. Propose the tags as an
IaC diff for the owners; never guess a shelf life and never tag resources directly without
approval. The register's `decision` and `review_date` columns are for owners.

### 4. Remediate (propose, then apply only after approval)
Work the backlog top down, one front door at a time, using `reference/runbooks.md`:
- Find the IaC that owns the resource first (search the repo for the listener, API or server).
  Propose the change there, not in the console. A console change lasts until the next apply.
- Set the policy explicitly. CLI, CloudFormation, CDK and Terraform default to classical policies.
- Before the change: check access logs for TLS 1.0/1.1 or non-forward-secret clients; the PQ
  policies drop those. ML-KEM itself does not break classical clients.
- Write the old policy name into the change record. Rollback is the same command with it.
- For signatures: pilot ML-DSA in KMS, Private CA or Roles Anywhere (`reference/runbooks.md`).
  Do not migrate production trust chains until every verifier supports ML-DSA.
Items that wait on AWS (ACM public certificates, CloudFront signed URLs, Cognito, Signer, tools
that opt out of ML-KEM) go in the register as "accept until" with a review date.

### 5. Verify
After each change, and on a schedule (details and queries in `reference/verify.md`):

    scripts/pqscope.sh probe my-alb-123.eu-west-1.elb.amazonaws.com:443   # real handshake, exits 1 if not PQ
    scripts/pqc-config-rules.sh                                         # dry-run: the three rules
    scripts/pqc-config-rules.sh --apply                                 # after approval
    scripts/pqscope.sh scorecard -in /out/this-month.cbom.json -prev /out/last-month.cbom.json

The Config rules need a configuration recorder that records listeners, API Gateway domains and
Transfer servers; the script says so if there is none. Suggest the Checkov policies from the
pqscope repo for CI, and the Athena queries for our own clients. Draft the monthly update from
`templates/monthly-update.md`; the scorecard exits 1 on any regression.

## Reporting
Per account and region: what was found, what changed, what a handshake verified, what is
waiting on whom, and the next three actions. Keep the user's numbers, never round "unknown" away.
