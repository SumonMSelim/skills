# Post-quantum readiness: [month]

Scope: [accounts and regions scanned], scan of [date].

[paste the output of: pqscope scorecard -in this-month.cbom.json -prev last-month.cbom.json]

- **Our clients to AWS:** [pq_percent]% of calls used hybrid ML-KEM ([previous]% last month).
  Top classical callers: [from the Athena "who is still classical" query].
- **Exceptions past their review date:** [count, with owners].
- **Waiting on AWS:** [for example ACM ML-DSA certificates, Cognito, CloudFront signed URLs].
- **Next month:** [three actions, each with an owner].

Regressions are listed first and need an owner and a date before this goes out.
