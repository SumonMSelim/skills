# Facts (snapshot, last checked 2026-12-31)

Re-verify before advising. Every line links to the page it came from. Where a line says "lab",
it was tested in an AWS account on that date, in eu-west-1.

## Deadlines and method

| Source | What it says |
|---|---|
| [NIST transition schedule](https://csrc.nist.gov/projects/crypto-transitions/timelines) (30 Dec 2026, supersedes the IR 8547 dates) | Curves under 384 bits (P-256, Ed25519, ECDH P-256) deprecated now; new signatures and new key establishment disallowed after 31 Dec 2027. RSA 2048+, P-384, P-521 and Ed448 deprecated after 31 Dec 2028, disallowed from 2033. General disallowance of quantum-vulnerable algorithms planned after 2032. Verifying existing signatures stays allowed as legacy use. A disallowed scheme "can still be one input to an approved composite (hybrid)" key establishment with ML-KEM, so `X25519MLKEM768` stays fine. |
| [NIST IR 8547](https://csrc.nist.gov/pubs/ir/8547/final) (final, Oct 2026) | "Systems that protect data with long-term confidentiality needs warrant the earliest transitions." Its 2030 and 2035 dates are superseded. |
| [Chrome root program](https://groups.google.com/a/ccadb.org/g/public/c/E4M_IG6VT_o) (3 Dec 2026) | From 15 Mar 2027, Chrome rejects TLS chains with a P-256 key in any CA certificate (root, intermediate or cross-sign). Leaf keys are not affected yet. |
| [EU roadmap](https://digital-strategy.ec.europa.eu/en/library/coordinated-implementation-roadmap-transition-post-quantum-cryptography) (Jun 2025) | High risk "if compromising confidentiality after 10 years or more would still cause significant damage": migrate by end of 2030. Medium risk by 2035. |
| US OMB M-26-15 (Jun 2026) | Key exchange 2028 to 2030, signatures 2031. A "dynamic, continuously updated inventory" as a CBOM. "Ensure all systems are cryptographically agile." |
| [UK NCSC](https://www.ncsc.gov.uk/guidance/pqc-migration-timelines) | Discovery by 2028, priority migration by 2031, all by 2035. |
| [BSI](https://www.bsi.bund.de/EN/Themen/Unternehmen-und-Organisationen/Informationen-und-Empfehlungen/Quantentechnologien-und-Post-Quanten-Kryptografie/quantentechnologien-und-post-quanten-kryptografie_node.html) | "It is primarily the key-agreement schemes that are initially threatened." Hybrid recommended. |
| [RFC 10024](https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/) (Aug 2026) | Hybrid TLS 1.3 groups: `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`. |

## What AWS does for you

- AWS endpoints (KMS, ACM, Secrets Manager, IAM, S3, CloudFront viewers and more) offer hybrid
  ML-KEM. Whether a call uses it depends on the client. CloudTrail records the result in
  `tlsDetails.keyExchange` ([record contents](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-event-reference-record-contents.html)).
- Load balancers, API Gateway and Transfer Family need a PQ policy: "on the customers' side of the
  shared responsibility model".
- CloudFront viewer TLS 1.3 negotiates ML-KEM with no setting. Connections to origins are classical
  ([viewer ciphers](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html)).

## PQ policies (list them live, names keep being added)

- ALB/NLB ([ALB](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html), [NLB](https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html)): names containing `-PQ-`. AWS recommends `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` (FIPS twin `...-Res-FIPS-PQ-2025-09`). Lab: 15 such names in eu-west-1, including `CNSA2` policies dated `2026-07`.
- API Gateway REST, Regional or private ([list](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-security-policies-list.html)): `SecurityPolicy_TLS13_1_2_PQ_2025_09`, `..._PFS_PQ_2025_09`, `..._FIPS_PQ_2025_09`, `..._FIPS_PFS_PQ_2025_09`. Enhanced policies need an endpoint access mode (`BASIC`, then `STRICT`).
- Transfer Family ([PQ policies](https://docs.aws.amazon.com/transfer/latest/userguide/post-quantum-security-policies.html)): `TransferSecurityPolicy-2025-03` and `-FIPS-2025-03`; ML-KEM key exchange names start with `mlkem`. Lab: the API in eu-west-1 did not list `-FIPS-2025-03`, and `-AS2Restricted-2025-07` also offers ML-KEM.
- TLS 1.3 alone is not PQ. Lab: `ELBSecurityPolicy-TLS13-1-2-2021-06` and `-TLS13-1-3-2021-06` negotiated classical `X25519`.

## Defaults that create classical endpoints

- Load balancers: the console defaults to the PQ policy; CLI, CloudFormation and CDK default to `ELBSecurityPolicy-2016-08`. Lab: Terraform got `2016-08` too, and Transfer servers got the 2018 policy.
- The Terraform AWS provider builds with `godebug tlsmlkem=0` ("This causes errors with AWS Network Firewall"), so its own calls to AWS are classical. Lab: 60 of 60 KMS calls `x25519`.

## Clients ([SDK PQ-TLS table](https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html))

Go SDK built with Go 1.24+; Java SDK v2.35.11+ with the CRT HTTP client; Node.js 22.20 / 24.9+;
Python when the interpreter links OpenSSL 3.5+ (on Amazon Linux 2023 also the `DEFAULT:PQ` crypto
policy); AWS CLI v2 Linux installer 2.34.54+. Lab: the same boto3 was classical on OpenSSL 1.1.1
and hybrid on OpenSSL 3.5.

## Signatures

- KMS: `ML_DSA_44/65/87` signing keys ([key specs](https://docs.aws.amazon.com/kms/latest/developerguide/symm-asymm-choose-key-spec.html)); RAW messages up to 4096 bytes. Lab: a 3,309-byte ML-DSA-65 signature verified with OpenSSL 3.5.
- Private CA: ML-DSA CAs. It copies the CSR's key "without validating its algorithm": an ML-DSA CA also signs ECDSA leaves (lab).
- IAM Roles Anywhere: ML-DSA trust anchors, credential helper 1.8.0+.
- Not yet ML-DSA: ACM (import refused; a private request from an ML-DSA CA fails later with `PCA_INVALID_ARGS`, lab), CloudFront signed-URL keys (RSA 2048, ECDSA 256), Cognito (RS256), AWS Signer (ECDSA). AWS's goal for ACM: end of 2027.
- Policy: `kms:KeySpec` can block weak specs (lab: ML_DSA_44 denied). Private CA has no algorithm condition key.

## Verification traps

- Security Hub ELB.17 and APIGateway.11 pass classical TLS 1.3 policies; lists "not customizable". Lab: ELB.17 PASSED for a listener that negotiated `X25519`. Transfer Family has no policy control.
- The documented Athena CloudTrail table has no `keyexchange` field in `tlsdetails`; add it.
- CloudTrail Lake "will no longer be open to new customers starting May 31, 2026".
- AWS Config checks the setting, not the handshake. Lab: rules flipped about 2 minutes after a change; first discovery after enabling a recorder took about 20 minutes.
