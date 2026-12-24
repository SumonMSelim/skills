# pqc-aws-readiness

A [Claude Code](https://claude.com/claude-code) skill for running a post-quantum cryptography (PQC)
readiness program on AWS. It finds quantum-vulnerable cryptography, ranks it, proposes the fixes
and verifies them, in one loop: **discover, prioritize, remediate, verify**.

It is the companion to the article series
[Post-Quantum Readiness on AWS](https://www.sumonselim.com/pqc-aws-part1-strategy-and-framework/)
and drives the open-source tool [pqscope](https://github.com/SumonMSelim/pqscope).

## What it does

| Phase | What the agent does | Changes anything? |
|---|---|---|
| Discover | Runs `pqscope aws discover` and explains the CBOM in plain words: KMS keys, ACM and Private CA certificates, TLS policies on ALB, NLB, API Gateway and CloudFront, Transfer Family SSH policies, CloudFront signing keys, Roles Anywhere trust anchors, Cognito. | No |
| Prioritize | Ranks findings into P1, P2 and P3 by purpose and data shelf life, drafts the risk register, and proposes `pqc:shelf-life` and `pqc:owner` tags as an IaC diff. | No |
| Remediate | Finds the IaC that owns each resource and proposes the change to a post-quantum policy, with rollout checks and the rollback command. ML-DSA pilots for signatures. | Only after you approve each change |
| Verify | Probes real handshakes, shows or deploys AWS Config rules that accept only PQ policies, points CI at the Checkov policies, gives the Athena queries for your own clients, and drafts the monthly update from `pqscope scorecard`. | Config rules only with `--apply`, after approval |

## Install

    git clone https://github.com/SumonMSelim/skills.git ~/src/skills
    mkdir -p ~/.claude/skills
    ln -s ~/src/skills/pqc-aws-readiness ~/.claude/skills/pqc-aws-readiness

Start a new Claude Code session afterwards.

## Prerequisites

- Docker (pqscope runs in a container).
- AWS CLI v2 and an AWS profile (`aws sso login --profile <name>`). For discovery, the read-only
  policy in pqscope's `iam/pqscope-read.json` is enough. Deploying the Config rules needs
  `config:PutConfigRule` and a configuration recorder in the region.
- Optional: Checkov in CI, Athena on an organization CloudTrail trail.

## How to use

Ask in plain words, or call it by name:

    /pqc-aws-readiness is our production account ready for post-quantum TLS?
    /pqc-aws-readiness rank last week's inventory and draft the risk register
    /pqc-aws-readiness move the portal load balancer to a PQ policy
    /pqc-aws-readiness draft this month's update for leadership

The scripts also work on their own:

    AWS_PROFILE=prod scripts/pqscope.sh aws discover -regions eu-west-1 -o /out/inventory.cbom.json
    AWS_PROFILE=prod scripts/pqc-config-rules.sh            # dry-run: prints the three rules
    AWS_PROFILE=prod scripts/pqc-config-rules.sh --apply    # creates them
    AWS_PROFILE=prod scripts/pqc-config-rules.sh --delete   # removes them

`scripts/pqscope.sh` mounts the current directory at `/out` and `~/.aws` read-only. Set
`PQSCOPE_IMAGE` to use another image, for example a local build.

## What it changes

Nothing by default. `pqc-config-rules.sh --apply` creates or updates three AWS Config rules named
`pqc-*` in the current region; `--delete` removes them. Every other change (a listener policy, an
IaC diff, a tag) is shown to you first and made only after you approve it.

## Limitations

- AWS only for now. Other clouds, Kubernetes and standalone VMs come later.
- pqscope reads AWS configuration. TLS libraries inside images, traffic between your own services
  and partner connections need other tools (Amazon Inspector SBOM export, CBOMkit) and probes.
- AWS Config rules check settings, not handshakes. The probe is the proof.
- Facts in `reference/facts.md` are a snapshot from 24 December 2026. The skill re-checks them,
  and you should too.

## License

MIT. See [LICENSE](LICENSE).
