# Runbooks

Change one front door at a time, highest priority first. Make the change in the IaC that owns the
resource. Show the user the command or diff, wait for approval, then gate on a probe.

## Front doors

| Service | Change | Policy |
|---|---|---|
| ALB, NLB | `aws elbv2 modify-listener --listener-arn ARN --ssl-policy POLICY` | `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` |
| API Gateway REST (Regional, private) | `aws apigateway update-rest-api` (policy + `BASIC`), then `create-deployment` | `SecurityPolicy_TLS13_1_2_PFS_PQ_2025_09` |
| API Gateway custom domain | `aws apigateway update-domain-name --patch-operations op=replace,path=/securityPolicy,value=POLICY` | same |
| Transfer Family SFTP | `aws transfer update-server --server-id ID --security-policy-name POLICY` | `TransferSecurityPolicy-2025-03` |
| CloudFront viewers | nothing | TLS 1.3 negotiates ML-KEM |

    aws elbv2 modify-listener --listener-arn "$LISTENER_ARN" \
      --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09

    aws apigateway update-rest-api --rest-api-id "$API_ID" --patch-operations \
      op=replace,path=/securityPolicy,value=SecurityPolicy_TLS13_1_2_PFS_PQ_2025_09 \
      op=replace,path=/endpointAccessMode,value=BASIC
    aws apigateway create-deployment --rest-api-id "$API_ID" --stage-name "$STAGE"

    aws transfer update-server --server-id "$SERVER_ID" \
      --security-policy-name TransferSecurityPolicy-2025-03

Terraform: `ssl_policy` on `aws_lb_listener`, `security_policy` (+ `endpoint_access_mode`) on
`aws_api_gateway_domain_name`, `security_policy_name` on `aws_transfer_server`. Set them
explicitly and change the shared module defaults.

Service details:
- API Gateway: the update "takes about 15 minutes". Move to `STRICT` only after traffic and access
  logs look right; STRICT back to BASIC leaves the endpoint unavailable for about 15 minutes. The
  `PFS` variant is the one APIGateway.11 accepts. HTTP and WebSocket APIs list only `TLS_1_2`: probe them.
- Transfer Family: FIPS to non-FIPS (or back) needs the server OFFLINE. Non-FIPS to non-FIPS did
  not in the lab (seconds, stayed ONLINE).
- Load balancers with several secure listeners: AWS says their policies must be compatible and
  lists plain TLS and PQ policies as "Not Compatible". The API accepted mixed listeners in the lab,
  so nothing will warn you. Move all listeners of one load balancer in one change.
- AWS warns a policy update "can result in disruptions if the load balancer is handling a high
  volume of traffic". For busy load balancers, use an extra load balancer or an LCU reservation.
- Middleboxes: a hybrid key share makes the ClientHello larger. Probe through the corporate proxy,
  partner VPN and any inspection firewall.

## Rollout steps

1. Check access logs for TLS 1.0, TLS 1.1 and non-forward-secret ciphers. PQ policies refuse them.
   Classical TLS 1.2 ECDHE and TLS 1.3 clients keep working.
2. Write the old policy name into the change record. Rollback is the same command with it.
3. Change one resource, then `scripts/pqscope.sh probe host:port`. It exits 1 if the endpoint
   did not negotiate PQ or the classical client failed. Lab timings: ALB about 20 s, NLB about
   90 s, REST API within 5 minutes.
4. Watch errors, then move on.

## Clients calling AWS

The fix is usually the runtime or base image, not code: Go 1.24+, Node 22.20 / 24.9+, Python on
OpenSSL 3.5+, Java SDK 2.35.11+ with the CRT client, AWS CLI v2.34.54+. Secrets Manager Agent
2.0.0+, Lambda extension 19+ and the Secrets and Configuration Provider 2.0.0+ add PQ TLS.
Tools that opt out (the Terraform AWS provider) go in the risk register as "accept until".

## Signature pilots (do not migrate production trust chains yet)

    # Sign releases with an ML-DSA key in KMS; verify offline with OpenSSL 3.5
    aws kms create-key --key-spec ML_DSA_65 --key-usage SIGN_VERIFY
    aws kms sign --key-id "$KEY" --message fileb://release.sha256 --message-type RAW \
      --signing-algorithm ML_DSA_SHAKE_256 --query Signature --output text | base64 -d > release.sig
    aws kms get-public-key --key-id "$KEY" --query PublicKey --output text | base64 -d > pub.der
    openssl dgst -verify pub.der -signature release.sig release.sha256

Private CA: ML-DSA-87 for roots, ML-DSA-65 below. Roles Anywhere: ML-DSA trust anchor from that
CA. Block `ML_DSA_44` with a `kms:KeySpec` deny. Keep the algorithm in config, short lifetimes,
no pinning. ACM, CloudFront signed URLs, Cognito and Signer wait on AWS: register with a review date.
