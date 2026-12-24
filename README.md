# skills

**Claude Code skills for security and cloud work, each one tested before it ships.**

<p>
  <a href="https://github.com/SumonMSelim/skills/actions/workflows/lint.yml"><img alt="Lint" src="https://img.shields.io/github/actions/workflow/status/SumonMSelim/skills/lint.yml?style=for-the-badge&label=Lint"></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/SumonMSelim/skills"><img alt="OpenSSF Scorecard" src="https://img.shields.io/ossf-scorecard/github.com/SumonMSelim/skills?style=for-the-badge&label=Scorecard"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue?style=for-the-badge"></a>
</p>

<p>
  <a href="#skills">Skills</a> ·
  <a href="#install">Install</a> ·
  <a href="#use">Use</a> ·
  <a href="#safety">Safety</a> ·
  <a href="#contributing">Contributing</a> ·
  <a href="#security">Security</a> ·
  <a href="#license">License</a>
</p>

A collection of [Claude Code](https://claude.com/claude-code) skills I create or use. Each skill is one folder:

- `SKILL.md` says when the skill triggers and the steps the agent follows.
- `README.md` covers install notes, usage and limits.
- `scripts/`, `reference/` and `templates/` hold what the agent runs and reads.

## Skills

| Skill | What it does | Changes your system? |
|---|---|---|
| [`aws-architecture-diagram`](aws-architecture-diagram/) | Reads IaC and application code and generates an AWS reference-style architecture diagram (SVG, HTML, PNG) with official icons. | Writes diagram files only. |
| [`php2shell-defense`](php2shell-defense/) | Defensive response to the PHP runtime RCEs CVE-2026-109618 / CVE-2026-109619 ("PHP2Shell"): inventory, patch when available, temporary mitigation when it is not (config, edge block, firewall, offline), verification on the serving SAPI, exploitation hunt. Every change after your approval. No exploit code. | Only with `--apply`; see its README. |
| [`pqc-aws-readiness`](pqc-aws-readiness/) | Post-quantum cryptography readiness on AWS: discover quantum-vulnerable crypto with [pqscope](https://github.com/SumonMSelim/pqscope), rank it by shelf life, propose fixes to hybrid ML-KEM and ML-DSA, and verify with Config rules, handshakes and a monthly scorecard. | Only Config rules with `--apply`, or changes you approve; see its README. |

## Install

Claude Code loads skills from `~/.claude/skills/` (all projects) or `<repo>/.claude/skills/` (one project). Clone this repo and link the skills you want:

```sh
git clone https://github.com/SumonMSelim/skills.git ~/src/skills
mkdir -p ~/.claude/skills
ln -s ~/src/skills/aws-architecture-diagram ~/.claude/skills/aws-architecture-diagram
ln -s ~/src/skills/php2shell-defense ~/.claude/skills/php2shell-defense
ln -s ~/src/skills/pqc-aws-readiness ~/.claude/skills/pqc-aws-readiness
```

Or copy a single folder instead of linking. Start a new Claude Code session afterwards.

## Use

Skills trigger on their own when your request matches the `description` in their `SKILL.md`. You can also call one by name:

```text
/aws-architecture-diagram <request>
/php2shell-defense <request>
/pqc-aws-readiness <request>
```

Skills that act on servers do not need Claude installed there. Run Claude Code locally. The agent works over your existing `ssh` access and shows every change before it applies it.

## Safety

- **Read first.** Every skill starts with read-only checks.
- **Dry run by default.** Scripts that change anything do so only with `--apply`, after you approve.
- **No secrets.** Skills never read credential files. Cloud access goes through your own profile, mounted read-only where a container is used.

Everything here is provided "as is", without warranty of any kind. Read a skill's README and its dry-run output before you apply anything.

## Contributing

Bug reports and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first. This project follows a [Code of Conduct](CODE_OF_CONDUCT.md).

## Security

Do not report a vulnerability in a public issue. See [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE), unless a skill folder states otherwise.
