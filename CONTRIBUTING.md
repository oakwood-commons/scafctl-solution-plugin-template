# Contributing to scafctl-solution-plugin-template

Thank you for your interest in contributing!

## Prerequisites

- [scafctl CLI](https://github.com/oakwood-commons/scafctl/releases) (>= 0.50.0)
- Go 1.27.5+ and golangci-lint (needed for `scafctl run action validate`)

## Development Workflow

1. Fork and clone the repository
2. Create a feature branch: `git checkout -b feat/my-change`
3. Make your changes
4. Run the CI pipeline locally: `scafctl run action ci`
5. Commit with DCO sign-off: `git commit -s -S -m "feat: my change"`
6. Push and open a pull request

## Commit Conventions

All commits must:

- Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)
- Be GPG/SSH signed (`-S`)
- Include DCO sign-off (`-s` / `Signed-off-by:` line)

~~~bash
git commit -s -S -m "feat: add new template for X"
~~~

## Running Tests

~~~bash
scafctl run action lint       # Validate actions.yaml and scafctl/solution.yaml
scafctl run action test       # Run functional tests (CEL assertions)
scafctl run action validate   # Render output and verify generated projects pass CI
scafctl run action ci         # Full pipeline
~~~

## Solution Structure

- `scafctl/solution.yaml` -- Solution specification (resolvers, workflow, testing)
- `scafctl/templates/` -- Go template files (using `<%` / `%>` delimiters)
- `scafctl/static/` -- Static scaffold files (`REVIEW.md`, `.github/`)
- `actions.yaml` -- Root scafctl action definitions

## Template Conventions

- Use `<%` and `%>` as template delimiters (avoids conflicts with `{{`/`}}` in generated YAML)
- File placeholders: `PLUGIN_NAME` and `PKG_NAME` in paths are replaced at render time
- Files ending in `.tpl` have the extension stripped in output

## Versioning

- Breaking template changes: major version bump
- New template files or features: minor version bump
- Bug fixes and typo corrections: patch version bump

## Support SLA

- Triage: 1-2 weeks
- Review: 2 weeks
- Security reports: 48 hours (see SECURITY.md)
