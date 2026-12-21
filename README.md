# scafctl-solution-plugin-template

[![CI](https://github.com/oakwood-commons/scafctl-solution-plugin-template/actions/workflows/ci.yml/badge.svg)](https://github.com/oakwood-commons/scafctl-solution-plugin-template/actions/workflows/ci.yml)
![scafctl >= 0.50.0](https://img.shields.io/badge/scafctl-%3E%3D%200.50.0-blue)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

Scaffolds a complete scafctl plugin project (provider or auth-handler) with source
code, tests, build config, CI/CD pipelines, GitHub repo configuration, and Copilot
AI instructions.

## Prerequisites

- [scafctl CLI](https://github.com/oakwood-commons/scafctl/releases) >= 0.50.0
- Go 1.27.5+ (only needed if running locally without `create_repo=true`)
- [gh CLI](https://cli.github.com/) (only needed if using `create_repo=true`)

## Quick Start

### From the registry (recommended)

**Bash:**

~~~bash
scafctl run solution ghcr.io/oakwood-commons/solutions/plugin-template \
  -r name=scafctl-plugin-myecho \
  -r module=github.com/myorg/scafctl-plugin-myecho \
  -r description="Echoes input values" \
  -r plugin_type=provider \
  -r capabilities=from,transform
~~~

**PowerShell:**

~~~powershell
scafctl run solution ghcr.io/oakwood-commons/solutions/plugin-template `
    -r name=scafctl-plugin-myecho `
    -r module=github.com/myorg/scafctl-plugin-myecho `
    -r 'description=Echoes input values' `
    -r plugin_type=provider `
    -r capabilities=from,transform
~~~

### From a local clone

**Bash:**

```bash
git clone https://github.com/oakwood-commons/scafctl-solution-plugin-template.git
cd scafctl-solution-plugin-template

scafctl run solution -f scafctl/solution.yaml \
  -r name=scafctl-plugin-myecho \
  -r module=github.com/myorg/scafctl-plugin-myecho \
  -r description="Echoes input values" \
  -r plugin_type=provider \
  -r capabilities=from,transform
```

**PowerShell:**

~~~powershell
git clone https://github.com/oakwood-commons/scafctl-solution-plugin-template.git
cd scafctl-solution-plugin-template

scafctl run solution -f scafctl/solution.yaml `
    -r name=scafctl-plugin-myecho `
    -r module=github.com/myorg/scafctl-plugin-myecho `
    -r 'description=Echoes input values' `
    -r plugin_type=provider `
    -r capabilities=from,transform
~~~

### With GitHub repo creation

**Bash:**

```bash
scafctl run solution -f scafctl/solution.yaml \
  -r name=scafctl-plugin-myecho \
  -r module=github.com/myorg/scafctl-plugin-myecho \
  -r description="Echoes input values" \
  -r plugin_type=provider \
  -r capabilities=from,transform \
  -r create_repo=true \
  -r repo_visibility=public
```

**PowerShell:**

~~~powershell
scafctl run solution -f scafctl/solution.yaml `
    -r name=scafctl-plugin-myecho `
    -r module=github.com/myorg/scafctl-plugin-myecho `
    -r 'description=Echoes input values' `
    -r plugin_type=provider `
    -r capabilities=from,transform `
    -r create_repo=true `
    -r repo_visibility=public
~~~

## Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `name` | Yes | -- | Plugin name (3-60 chars, lowercase with hyphens). Convention: `scafctl-plugin-<name>` |
| `module` | Yes | -- | Go module path (e.g., `github.com/myorg/scafctl-plugin-echo`) |
| `description` | Yes | -- | Brief description of what the plugin does |
| `plugin_type` | No | `provider` | Plugin type: `provider` or `auth-handler` |
| `capabilities` | No | `from` | Comma-separated capabilities: `from`, `transform`, `action`, `validation`, `state`, `kubeconfig` |
| `output_mode` | No | `full` | Scaffold output mode: `full` (complete repository) or `ai-only` (`.github/` and `REVIEW.md` only) |
| `output_path` | No | `<name>` | Local output directory when `create_repo=false` (use `.` to update in place) |
| `create_repo` | No | `false` | Create a GitHub repository and push initial commit |
| `repo_visibility` | No | `public` | GitHub repo visibility: `public` or `private` |
| `codeowners` | No | `@<registry_owner>/maintainers` (`github.com` modules) | Default GitHub CODEOWNERS handle(s), e.g., `myorg/maintainers` or `username` (leading `@` added automatically; omitted by default for non-GitHub module hosts) |

## Generated Project Structure

### Provider plugin

~~~text
scafctl-plugin-myecho/
  .github/
    workflows/ci.yaml, release.yaml
    agents/go-reviewer.agent.md, go-fixer.agent.md, pr-reviewer.agent.md
    prompts/go-review.prompt.md, pr-review.prompt.md, provider-*.prompt.md, auth-handler-*.prompt.md
    instructions/go-conventions.instructions.md, go-testing.instructions.md, scafctl-provider.instructions.md, scafctl-auth-handler.instructions.md
    CODEOWNERS, SECURITY.md, copilot-instructions.md
    ISSUE_TEMPLATE/bug_report.md, feature_request.md
    PULL_REQUEST_TEMPLATE.md
  cmd/scafctl-plugin-myecho/main.go
  examples/solution.yaml
  internal/myecho/provider.go
  internal/myecho/provider_test.go
  .gitignore, .golangci.yml, .goreleaser.yaml
  AGENTS.md, CODE_OF_CONDUCT.md, CONTRIBUTING.md, LICENSE, README.md, REVIEW.md
  actions.yaml, codecov.yml, go.mod
~~~

### Auth-handler plugin

Same structure but with `auth_handler.go` / `auth_handler_test.go` instead of
`provider.go` / `provider_test.go`.

## Features

- **Provider and auth-handler** plugin types
- **Complete GitHub Actions CI/CD** (delegating to shared `go-ci.yml@v1` and `plugin-release.yml@v1`)
- **Branch and tag protection** rulesets (when `create_repo=true`, skipped on `oakwood-commons` where org-config manages rulesets)
- **Centralized Renovate** dependency updates (`oakwood-commons/renovate` on `oakwood-commons`) with GitHub vulnerability alerts enabled when `create_repo=true`
- **CodeQL Default Setup** for security scanning (when `create_repo=true`)
- **DCO enforcement** on all commits (via `go-ci.yml@v1`)
- **GoReleaser v2** 6-platform builds (`linux`, `darwin`, `windows` x `amd64`, `arm64`) with keyless Cosign signing and `GITHUB_TOKEN` catalog publishing
- **Copilot AI instructions** (`AGENTS.md`, `REVIEW.md`, `.github/copilot-instructions.md`) for development and review assistance
- **Runnable sample solution** (`examples/solution.yaml`) and local **`actions.yaml`** workflow tasks
- **Issue and PR templates**
- **Codecov** integration

## Versioning

This solution follows semver:

- **Major**: Breaking template changes (generated output structure differs)
- **Minor**: New template files or features
- **Patch**: Bug fixes and typo corrections

## Development

Repository tasks live in [actions.yaml](actions.yaml):

~~~bash
scafctl run action lint           # Validate actions.yaml and scafctl/solution.yaml
scafctl run action test           # Run functional tests (CEL assertions against resolver outputs)
scafctl run action validate       # Render and verify generated Go projects, actions.yaml CI, and examples
scafctl run action ci             # Full pipeline: lint + test + validate
scafctl run action package-local  # Package plugin-template@0.0.0-local into local catalog
~~~

## Publishing

Tagged releases (`v*`) trigger `.github/workflows/release.yml`, which packages the solution with `scafctl package solution`, pushes to `oci://ghcr.io/oakwood-commons` using `GITHUB_TOKEN`, signs with keyless Cosign, and refreshes the catalog index on non-prerelease tags.

To test packaging and catalog execution locally:

~~~bash
scafctl run action package-local
scafctl run solution --catalog local plugin-template@0.0.0-local \
  -r name=scafctl-plugin-myecho \
  -r module=github.com/myorg/scafctl-plugin-myecho \
  -r description="Echoes input values"
~~~

## Examples

See the [examples/](examples/) directory for invocation scripts (bash and PowerShell):

| Scenario | Bash | PowerShell |
|----------|------|------------|
| Minimal provider plugin | `provider-basic.sh` | `provider-basic.ps1` |
| Provider with all capabilities | `provider-multi-cap.sh` | `provider-multi-cap.ps1` |
| Auth-handler plugin | `auth-handler.sh` | `auth-handler.ps1` |
| Full repo creation flow | `with-github-repo.sh` | `with-github-repo.ps1` |

## Links

- [scafctl](https://github.com/oakwood-commons/scafctl) -- Main CLI tool
- [Plugin SDK](https://github.com/oakwood-commons/scafctl-plugin-sdk) -- SDK for plugin development
- [Provider Authoring Guide](https://github.com/oakwood-commons/scafctl/blob/main/docs/tutorials/plugin-development.md)

## License

[Apache License 2.0](LICENSE)
