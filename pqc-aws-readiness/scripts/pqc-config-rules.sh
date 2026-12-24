#!/bin/sh
# Show, create or remove three AWS Config rules that accept only post-quantum (PQ) policies:
#   pqc-elbv2-listener-policy     ALB HTTPS and NLB TLS listeners  (managed rule)
#   pqc-apigateway-domain-policy  API Gateway custom domains        (managed rule)
#   pqc-transfer-server-policy    Transfer Family servers           (Guard custom policy rule)
# Security Hub ELB.17 and APIGateway.11 also pass classical TLS 1.3 policies, so they are no PQC check.
#
# Usage: pqc-config-rules.sh [--apply | --delete]   (default: dry-run, prints the rules)
# Needs the AWS CLI v2. Region and account come from AWS_PROFILE / AWS_REGION. One region per run.
set -eu
mode="${1:-dry-run}"
case "$mode" in dry-run|--apply|--delete) ;; *) echo "usage: $0 [--apply | --delete]" >&2; exit 2 ;; esac

rules="pqc-elbv2-listener-policy pqc-apigateway-domain-policy pqc-transfer-server-policy"
if [ "$mode" = "--delete" ]; then
  for r in $rules; do
    aws configservice delete-config-rule --config-rule-name "$r" && echo "deleted $r"
  done
  exit 0
fi

# Build the lists from the live API: AWS keeps adding PQ policies.
elb=$(aws elbv2 describe-ssl-policies --query "SslPolicies[?contains(Name,'-PQ-')].Name" --output text | tr -s '\t\n' ',' | sed 's/,$//')
transfer=""
for p in $(aws transfer list-security-policies --query 'SecurityPolicyNames' --output text); do
  case "$p" in TransferSecurityPolicy-*) ;; *) continue ;; esac
  if aws transfer describe-security-policy --security-policy-name "$p" --query 'SecurityPolicy.SshKexs' --output text | grep -q mlkem; then
    transfer="$transfer${transfer:+, }\"$p\""
  fi
done
# Valid PQ values listed for the managed rule apigateway-domain-name-tls-check.
apigw="SecurityPolicy_TLS13_1_2_PQ_2025_09,SecurityPolicy_TLS13_1_2_PFS_PQ_2025_09,SecurityPolicy_TLS13_1_2_FIPS_PQ_2025_09,SecurityPolicy_TLS13_1_2_FIPS_PFS_PQ_2025_09"
[ -n "$elb" ] || { echo "no PQ load balancer policies found in this region" >&2; exit 1; }
[ -n "$transfer" ] || { echo "no Transfer Family policy with ML-KEM found in this region" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/elbv2.json" <<JSON
{"ConfigRuleName": "pqc-elbv2-listener-policy",
 "Description": "ALB HTTPS and NLB TLS listeners must use a post-quantum (PQ) security policy.",
 "Scope": {"ComplianceResourceTypes": ["AWS::ElasticLoadBalancingV2::Listener"]},
 "Source": {"Owner": "AWS", "SourceIdentifier": "ELBV2_PREDEFINED_SECURITY_POLICY_SSL_CHECK"},
 "InputParameters": "{\"sslPolicies\":\"$elb\"}"}
JSON
cat > "$tmp/apigw.json" <<JSON
{"ConfigRuleName": "pqc-apigateway-domain-policy",
 "Description": "API Gateway custom domains must use a post-quantum (PQ) security policy.",
 "Scope": {"ComplianceResourceTypes": ["AWS::ApiGateway::DomainName"]},
 "Source": {"Owner": "AWS", "SourceIdentifier": "APIGATEWAY_DOMAIN_NAME_TLS_CHECK"},
 "InputParameters": "{\"allowedSecurityPolicies\":\"$apigw\"}"}
JSON
guard="rule transfer_pq_ssh_policy when resourceType == \"AWS::Transfer::Server\" { configuration.SecurityPolicyName IN [$transfer] }"
guard=$(printf '%s' "$guard" | sed 's/\\/\\\\/g; s/"/\\"/g') # escape once for JSON
cat > "$tmp/transfer.json" <<JSON
{"ConfigRuleName": "pqc-transfer-server-policy",
 "Description": "Transfer Family servers must use an SSH security policy with ML-KEM key exchange.",
 "Scope": {"ComplianceResourceTypes": ["AWS::Transfer::Server"]},
 "Source": {"Owner": "CUSTOM_POLICY",
  "SourceDetails": [{"EventSource": "aws.config", "MessageType": "ConfigurationItemChangeNotification"},
                    {"EventSource": "aws.config", "MessageType": "OversizedConfigurationItemChangeNotification"}],
  "CustomPolicyDetails": {"PolicyRuntime": "guard-2.x.x", "PolicyText": "$guard"}}}
JSON

recorders=$(aws configservice describe-configuration-recorders --query 'length(ConfigurationRecorders)' --output text)
[ "$recorders" != "0" ] || echo "warning: no AWS Config recorder in this region. The rules will not evaluate until one records listeners, API Gateway domains and Transfer servers." >&2

for f in elbv2 apigw transfer; do
  if [ "$mode" = "--apply" ]; then
    aws configservice put-config-rule --config-rule "file://$tmp/$f.json"
    echo "created or updated $(sed -n 's/.*"ConfigRuleName": "\([^"]*\)".*/\1/p' "$tmp/$f.json")"
  else
    cat "$tmp/$f.json"; echo
  fi
done
[ "$mode" = "--apply" ] || echo "dry-run: nothing changed. Run with --apply to create these rules." >&2
