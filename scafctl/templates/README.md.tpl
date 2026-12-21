# <% .name %>

<% .description %>

## Names

This plugin uses the following names across different surfaces:

| Surface | Value |
|---------|-------|
| Repository | `<% .name %>` |
| Go module | `<% .module %>` |
| Binary | `<% .name %>` |
<% if eq .plugin_type "auth-handler" -%>
| Handler name | `<% .handler_name %>` |
| Catalog artifact | `<% .handler_name %>` |

The **handler name** is what users reference in solutions (`authProvider: <% .handler_name %>`).
It comes from the RPC contract (`GetAuthHandlers`), not from the binary filename.
<%- else -%>
| Provider name | `<% .provider_name %>` |
| Catalog artifact | `<% .provider_name %>` |

The **provider name** is what users reference in solutions (`provider: <% .provider_name %>`).
It comes from the RPC contract (`GetProviders` / `GetProviderDescriptor`), not from
the binary filename.
<%- end %>

## Installation

~~~bash
# Build from source using scafctl actions.yaml
scafctl run action build

# Or download from releases
gh release download --repo <% .repo_path %>
~~~

## Usage

<% if eq .plugin_type "auth-handler" -%>
Declare the `<% .handler_name %>` plugin in `bundle.plugins`, authenticate, and reference it in HTTP requests (see [examples/solution.yaml](examples/solution.yaml) for a complete example):

~~~bash
scafctl auth login <% .handler_name %>
~~~

~~~yaml
bundle:
  plugins:
    - name: <% .handler_name %>
      kind: auth-handler
      version: ">=0.1.0"

spec:
  resolvers:
    data:
      resolve:
        with:
          - provider: http
            inputs:
              url: https://api.example.com/v1/resource
              authProvider: <% .handler_name %>
~~~
<%- else -%>
Declare the `<% .provider_name %>` plugin in `bundle.plugins` and reference the **<% .provider_name %>** provider in your solutions (see [examples/solution.yaml](examples/solution.yaml) for a complete example):

~~~yaml
bundle:
  plugins:
    - name: <% .provider_name %>
      kind: provider
      version: ">=0.1.0"

spec:
  resolvers:
    my-value:
      resolve:
        with:
          - provider: <% .provider_name %>
            inputs:
              value: "hello"
~~~
<%- end %>

## Development

Tasks are defined in [actions.yaml](actions.yaml) and executed with `scafctl`:

~~~bash
# Run tests with -race
scafctl run action test

# Run tests with atomic coverage
scafctl run action test-cover

# Check formatting (gofmt -s)
scafctl run action format-check

# Run linter
scafctl run action lint

# Build plugin binary
scafctl run action build

# Full local CI pipeline
scafctl run action ci
~~~

## Local Testing

After building, install the plugin into the local catalog and validate or run [examples/solution.yaml](examples/solution.yaml):

~~~bash
# 1. Build the binary
scafctl run action build

# 2. Package as a local catalog artifact
<%- if eq .plugin_type "auth-handler" %>
scafctl build plugin --force --name <% .handler_name %> --kind auth-handler --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
<%- else %>
scafctl build plugin --force --name <% .provider_name %> --kind provider --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
<%- end %>

# 3. Validate the sample solution against the host
scafctl validate -f examples/solution.yaml
<%- if eq .plugin_type "provider" %>

# 4. Run the sample solution end-to-end
scafctl run solution -f examples/solution.yaml
<%- end %>
~~~

## Release

Tagged releases (`v*`) trigger `.github/workflows/release.yaml`, which delegates to the shared `oakwood-commons/.github/.github/workflows/plugin-release.yml@v1` workflow:

1. Verifies tests with `-race`.
2. Builds all six platform archives (`linux`, `darwin`, `windows` x `amd64`, `arm64`) with GoReleaser v2, generates archive SBOMs, and signs release checksums with keyless Cosign.
3. Packages the multi-platform plugin artifact, pushes it to `oci://ghcr.io/<% .registry_owner %>`, signs it with keyless Cosign, and verifies the signature.
4. Refreshes the shared `catalog-index` on non-prerelease tags and verifies the published index version.

### Authentication

Release jobs authenticate to `ghcr.io` using the job-scoped `GITHUB_TOKEN` (`packages: write`) -- no static registry PAT is required. Ensure this repository has **Write** Actions access on the target `catalog-index` package so the index refresh step can update it.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

Apache-2.0 -- see [LICENSE](LICENSE) for details.
