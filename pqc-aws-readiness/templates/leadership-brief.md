# Post-quantum readiness: one-page brief

```text
Risk     Data we send today can be recorded and decrypted later.
Deadline NIST: RSA and elliptic curves deprecated after 2030, disallowed
         after 2035. EU: high-risk systems by end of 2030.
Status   AWS supports post-quantum TLS. Whether we use it depends on our
         clients and settings. Today: [what the first scan found].
Plan     Discover, prioritize, remediate, verify. Key exchange first.
Ask      [N engineer-weeks] this quarter, one owner per team, platform time.
Measure  Monthly: % of AWS calls using PQ key exchange, % of P1 items
         done, open exceptions past their review date.
```

## Who owns what

| Role | Owns | Never does |
|---|---|---|
| Program owner (security engineering) | Framework, inventory, checks, scorecard | Changes a service without its owner |
| Service owners | Shelf life of their data, their fixes | Dismiss a finding without writing down why |
| Platform team | Base images, shared TLS policies, IaC modules, the CI gate | Ship a default the checks cannot see |
| Leadership sponsor | Priority and time | Accept a risk with no owner or review date |
