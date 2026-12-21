name: Release

on:
  push:
    tags: ["v*"]

permissions: {}

jobs:
  release:
    uses: oakwood-commons/.github/.github/workflows/plugin-release.yml@v1
    permissions:
      contents: write
      packages: write
      id-token: write
    with:
      plugin_name: <% if eq .plugin_type "auth-handler" %><% .handler_name %><% else %><% .provider_name %><% end %>
      plugin_kind: <% .plugin_type %>
<%- if ne .registry_owner "oakwood-commons" %>
      catalog_registry: oci://ghcr.io/<% .registry_owner %>
<%- end %>
