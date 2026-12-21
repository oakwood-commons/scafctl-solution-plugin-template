# AGENTS.md

<%- if eq .plugin_type "auth-handler" %>
Agent guide for `<% .name %>`, a scafctl auth-handler plugin exposing the `<% .handler_name %>` auth handler.
<%- else %>
Agent guide for `<% .name %>`, a scafctl provider plugin exposing the `<% .provider_name %>` provider.
<%- end %>

## Commands

Repository tasks live in root `actions.yaml` (there is no `Taskfile.yaml`). Run them with `scafctl run action <name>`:

~~~bash
scafctl run action build         # Build dist/<% .name %> (CGO_ENABLED=0, .exe on Windows)
scafctl run action test          # Run unit tests with -race and -shuffle=on
scafctl run action test-cover    # Run tests with atomic coverage into cover/cover.out
scafctl run action format-check  # Fail if any Go file needs gofmt -s
scafctl run action lint          # Run golangci-lint run ./...
scafctl run action lint-fix      # Run golangci-lint run --fix ./...
scafctl run action bench         # Run benchmarks with memory allocation stats
scafctl run action clean         # Remove dist/, cover/, coverage.out
scafctl run action ci            # Full local gate: format-check, lint, test, build
~~~

Validate solution definitions after editing `actions.yaml` or `examples/solution.yaml`:

~~~bash
scafctl validate -f actions.yaml
scafctl validate -f examples/solution.yaml
~~~

To validate `examples/solution.yaml` against a locally built binary before publishing:

~~~bash
scafctl run action build
<%- if eq .plugin_type "auth-handler" %>
scafctl build plugin --force --name <% .handler_name %> --kind auth-handler --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
<%- else %>
scafctl build plugin --force --name <% .provider_name %> --kind provider --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
<%- end %>
scafctl validate -f examples/solution.yaml
~~~

## Package Layout

<%- if eq .plugin_type "auth-handler" %>
- `cmd/<% .name %>/main.go`: Plugin entrypoint calling `sdkplugin.ServeAuthHandler(&<% .pkg_name %>.Plugin{})`.
- `internal/<% .pkg_name %>/auth_handler.go`: `<% .pkg_name %>.Plugin` implementation of the scafctl `AuthHandlerPlugin` interface.
- `internal/<% .pkg_name %>/auth_handler_test.go`: Unit tests and benchmarks for `<% .pkg_name %>.Plugin`.
<%- else %>
- `cmd/<% .name %>/main.go`: Plugin entrypoint calling `sdkplugin.Serve(&<% .pkg_name %>.Plugin{})`.
- `internal/<% .pkg_name %>/provider.go`: `<% .pkg_name %>.Plugin` implementation of the scafctl `ProviderPlugin` interface.
- `internal/<% .pkg_name %>/provider_test.go`: Unit tests and benchmarks for `<% .pkg_name %>.Plugin`.
<%- end %>
- `actions.yaml`: Root scafctl Solution defining local and CI tasks.
- `examples/solution.yaml`: Minimal example solution exercising `<% if eq .plugin_type "auth-handler" %><% .handler_name %><% else %><% .provider_name %><% end %>`.
- `.github/workflows/ci.yaml`: Calls `oakwood-commons/.github/.github/workflows/go-ci.yml@v1` (`CI / DCO`, `CI / Lint`, `CI / Test`, `CI / Validate`).
- `.github/workflows/release.yaml`: Calls `oakwood-commons/.github/.github/workflows/plugin-release.yml@v1` (GoReleaser v2, Cosign signing, OCI catalog publish and index refresh via `GITHUB_TOKEN`).

## Key Invariants

<%- if eq .plugin_type "auth-handler" %>
- **Auth-handler contract coherence**: `GetAuthHandlers`, `ConfigureAuthHandler`, `Login`, `Logout`, `GetStatus`, `GetToken`, `ListCachedTokens`, `PurgeExpiredTokens`, `StopAuthHandler`, and `DetectAvailableFlows` must agree on `HandlerName` (`"<% .handler_name %>"`), advertised flows, and capabilities.
- **Stateless per-RPC profile and settings isolation**: Honor `auth.ProfileFromContext(ctx)` and `sdkplugin.RequestSettingsFromContext(ctx)` without racing on mutable plugin-global config, and never hold locks across external HTTP or browser I/O.
- **Token and secret hygiene**: Never log raw access tokens, refresh tokens, or secrets; namespace host secret-store keys under `scafctl.auth.<% .handler_name %>.` and isolate cached credentials by profile.
<%- else %>
- **Provider contract coherence**: `GetProviders`, `GetProviderDescriptor`, `ExecuteProvider`, `DescribeWhatIf`, `ConfigureProvider`, `ExecuteProviderStream`, `ExtractDependencies`, and `StopProvider` must agree on `ProviderName` (`"<% .provider_name %>"`), input schema, and capabilities. Every declared capability in `Descriptor.Capabilities` MUST have a matching entry in `Descriptor.OutputSchemas`.
- **Dry-run and WhatIf safety**: `DescribeWhatIf` must remain side-effect-free and must never expose raw secrets or tokens.
<%- end %>
- **Formatting and lint**: Keep all Go code `gofmt -s` clean and pass `golangci-lint` (`.golangci.yml`) and `go mod tidy` with no diff.
- **Testing**: Write table-driven tests using `testify`, keep tests `-race`-clean, and maintain 70%+ coverage on new or changed code.

## Commits and PRs

- Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).
- Every commit must include both DCO sign-off (`-s`) and a cryptographic signature (`-S`): `git commit -s -S`.
- Required pull request checks are `CI / DCO`, `CI / Lint`, `CI / Test`, and `CI / Validate`.
- Keep all code, comments, docs, and examples strictly public open-source content.
- Follow `REVIEW.md` for code review criteria.
