# Contributing

Read this file before you open an issue or a pull request.

## Report a bug or request a feature

Use the [GitHub issue tracker](https://github.com/SumonMSelim/skills/issues). Check for an existing issue first.

Include:

- the skill and the request you gave Claude Code
- what the agent did, and what you expected
- the script output, with hostnames, account IDs and other private details removed

## Open a pull request

1. For a new skill or a big change, open an issue first and agree on the plan.
2. Fork the repository and make your change.
3. Run ShellCheck on any script you touch: `docker run --rm -v "$PWD":/mnt -w /mnt koalaman/shellcheck:stable -S warning path/to/script.sh`. CI runs the same check on every script.
4. Open the pull request and watch CI.

## Rules for a skill

- **One folder per skill**, with `SKILL.md`, `README.md` and, if it differs from MIT, its own `LICENSE`.
- **`SKILL.md` starts with front matter** that has `name` and `description`. CI checks this.
- **Read-only first.** A skill inspects before it changes anything.
- **Dry run by default.** A script that changes a system needs `--apply`, and the skill asks the user before it uses it.
- **No credentials.** A skill never reads secret files or prints tokens.
- **Defensive only.** No exploit code.
- **Cite the source.** Facts about a product or a CVE link to the vendor's own page.
- **Test it for real.** Run the skill against a real system or a lab before you open the pull request, and say how in the pull request.

## Commits

- Use [Conventional Commits](https://www.conventionalcommits.org): `<type>[optional scope]: <description>`. Use the skill name as the scope, for example `fix(php2shell-defense): ...`.
- Write the subject in lower case. Keep it to 72 characters. Do not end it with a period. The body says why.
- The pull request title follows the same rules. Pull requests are squash merged, so the title becomes the commit.
- Do not credit an AI or tool in a commit message or pull request.

## Writing style

- Use short sentences and common words.
- Say the point first, then the reason.
- Do not use em dashes or emoji.
- Use US spelling and sentence case for headings.

## Code of Conduct

Read the [Code of Conduct](CODE_OF_CONDUCT.md). It applies to all project spaces.

## Report a security issue

Do not open a public issue, pull request or discussion. See [SECURITY.md](SECURITY.md).

## License

By contributing, you agree that your contribution is licensed under the [MIT License](LICENSE), or the license of the skill folder you change.
