# AGENTS.md

Agent guide for `oakwood-commons/scafctl-solution-plugin-template`, a scafctl solution repository that scaffolds Go `provider` and `auth-handler` plugin projects.

## Commands

Repository tasks live in root `actions.yaml` (there is no `Taskfile.yaml`). Run them with `scafctl run action <name>`:

~~~bash
scafctl run action lint           # Validate actions.yaml and scafctl/solution.yaml
scafctl run action test           # Run inline functional tests in scafctl/solution.yaml
scafctl run action validate       # Scaffold provider + auth-handler projects and run generated CI + example validation
scafctl run action ci             # Full local gate: lint, test, validate
scafctl run action package-local  # Package plugin-template@0.0.0-local into the local catalog
~~~

Validate solution definitions directly after editing `actions.yaml` or `scafctl/solution.yaml`:

~~~bash
scafctl validate -f actions.yaml
scafctl validate -f scafctl/solution.yaml
scafctl run resolver -f scafctl/solution.yaml
~~~

## Repository Layout

- `scafctl/solution.yaml`: Solution specification, resolvers, GitHub repo setup workflow, and functional tests (`bundle.include` packages `templates/**` and `static/**`).
- `scafctl/templates/`: Go templates using `<%` / `%>` delimiters (`.tpl` stripped on render; `PLUGIN_NAME` / `PKG_NAME` replaced in paths).
- `scafctl/static/`: Static scaffold files (`REVIEW.md` and `.github/**` AI customizations).
- `scripts/validate-output.sh`, `scripts/validate-output.ps1`: End-to-end scaffold compilation, `actions.yaml` CI, local plugin build, and `examples/solution.yaml` validation.
- `scripts/configure-repo.sh`, `scripts/configure-repo.ps1`: Repository ruleset and CodeQL Default Setup helpers.
- `actions.yaml`: Root scafctl Solution defining local and CI tasks.
- `.github/workflows/ci.yml`: Runs `lint-and-test`, `validate-output (provider)`, and `validate-output (auth-handler)` (exact branch-protection check names).
- `.github/workflows/release.yml`: Packages, pushes, Cosign-signs, verifies, and updates `catalog-index` using job-scoped `GITHUB_TOKEN`.

## Key Invariants

- **Template delimiter safety**: Scaffold templates use `<%` / `%>` delimiters so literal `{{` / `}}` in GoReleaser and GitHub Actions YAML passes through intact.
- **Catalog self-containment**: `scafctl/solution.yaml` bundles `templates/**` and `static/**` and resolves `templates` / `static` first (solution-relative during resolver phase), with `scafctl/templates` / `scafctl/static` as fallback.
- **SDK alignment**: Generated Go projects target Go `1.27.5` and `github.com/oakwood-commons/scafctl-plugin-sdk v0.20.0`, and generated repos delegate CI/release to `oakwood-commons/.github` reusable workflows using `GITHUB_TOKEN` (no `CATALOG_PUSH_TOKEN`).
- **Branch protection check names**: Keep job IDs `lint-and-test` and `validate-output` (`matrix.plugin_type: [provider, auth-handler]`) unchanged in `.github/workflows/ci.yml`.

## Commits and PRs

- Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).
- Every commit must include both DCO sign-off (`-s`) and a cryptographic signature (`-S`): `git commit -s -S`.
- Keep all code, comments, docs, and examples strictly public open-source content.
- Follow `REVIEW.md` for code review criteria.
