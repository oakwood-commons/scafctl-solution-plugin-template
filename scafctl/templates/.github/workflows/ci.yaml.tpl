name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}

permissions: {}

jobs:
  ci:
    name: CI
    uses: oakwood-commons/.github/.github/workflows/go-ci.yml@v1
    permissions:
      contents: read
    with:
      plugin_name: <% if eq .plugin_type "auth-handler" %><% .handler_name %><% else %><% .provider_name %><% end %>
      plugin_kind: <% .plugin_type %>
      binary_name: <% .name %>
    secrets:
      CODECOV_TOKEN: ${{ secrets.CODECOV_TOKEN }}
