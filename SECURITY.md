# Security policy

## Report a vulnerability

Do not open a public issue, pull request or discussion for a security problem.

Use GitHub private vulnerability reporting: the **Report a vulnerability** button on the [Security tab](https://github.com/SumonMSelim/skills/security). Include:

- what the problem is and what an attacker can do with it,
- the skill and the commit,
- steps to reproduce, a proof of concept or logs, if you have them.

## What happens next

- I acknowledge your report within 5 working days.
- I confirm or reject the problem and tell you my plan within 14 days.
- I fix confirmed problems and publish an advisory. I aim to disclose within 90 days of your report, and earlier if a fix ships earlier. We agree on the date together.
- I credit you in the advisory unless you ask me not to.

## Supported versions

Only the latest commit on `main` gets security fixes.

## Scope

In scope: every skill in this repository, its scripts, and the instructions in its `SKILL.md`.

Out of scope:

- a problem in Claude Code itself (report it to [Anthropic](https://www.anthropic.com/responsible-disclosure-policy))
- a problem in a tool a skill calls, such as pqscope or a cloud CLI, that does not depend on how the skill uses it (report it upstream)
- findings that need a compromised host or administrator access to begin with

A skill that changes a system without `--apply` or the user's approval, or that reads or prints a secret, is a security problem here. Report it privately too.

## Using the skills safely

- Read a skill's README and its dry-run output before you approve a change.
- Give cloud profiles only the permissions the skill's README lists.
- Treat skill output as internal data. It can list hostnames, account IDs and weak spots.

## Safe harbor

I will not take legal action against good-faith research under this policy. In return, please:

- avoid harm to users and their data
- stop testing once you have proof
- not access more data than you need
- give me enough time to fix the problem before you disclose it
