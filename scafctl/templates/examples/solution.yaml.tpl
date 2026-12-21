<%- if eq .plugin_type "auth-handler" -%>
# Minimal runnable example exercising the <% .handler_name %> auth handler.
#
# Local plugin setup (optional before publishing):
#   scafctl run action build
#   scafctl build plugin --force --name <% .handler_name %> --kind auth-handler --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
#
# Validate / Run:
#   scafctl validate -f examples/solution.yaml
#   scafctl auth login <% .handler_name %>
#   scafctl run solution -f examples/solution.yaml
apiVersion: scafctl.io/v1
kind: Solution

metadata:
  name: <% .example_metadata_name %>
  version: 1.0.0
  displayName: <% .example_display_name %>
  description: Minimal example solution demonstrating the <% .handler_name %> auth handler plugin.
  category: examples
  tags:
    - example
    - <% .handler_name %>
    - auth

bundle:
  plugins:
    - name: <% .handler_name %>
      kind: auth-handler
      version: ">=0.1.0"

spec:
  resolvers:
    data:
      description: Call an API authenticated by the <% .handler_name %> handler
      resolve:
        with:
          - provider: http
            inputs:
              url: https://api.example.com/v1/resource
              authProvider: <% .handler_name %>

  workflow:
    actions:
      show:
        description: Display the authenticated response
        provider: message
        inputs:
          data:
            rslvr: data
<%- else -%>
<%- $hasFrom := false -%>
<%- $hasTransform := false -%>
<%- $hasAction := false -%>
<%- $hasValidation := false -%>
<%- range .capabilities -%>
  <%- if eq . "from" -%><%- $hasFrom = true -%><%- end -%>
  <%- if eq . "transform" -%><%- $hasTransform = true -%><%- end -%>
  <%- if eq . "action" -%><%- $hasAction = true -%><%- end -%>
  <%- if eq . "validation" -%><%- $hasValidation = true -%><%- end -%>
<%- end -%>
# Minimal runnable example exercising the <% .provider_name %> provider plugin.
#
# Local plugin setup (optional before publishing):
#   scafctl run action build
#   scafctl build plugin --force --name <% .provider_name %> --kind provider --version 99.0.0 --platform "$(go env GOOS)/$(go env GOARCH)=dist/<% .name %>$(go env GOEXE)"
#
# Validate / Run:
#   scafctl validate -f examples/solution.yaml
#   scafctl run solution -f examples/solution.yaml
apiVersion: scafctl.io/v1
kind: Solution

metadata:
  name: <% .example_metadata_name %>
  version: 1.0.0
  displayName: <% .example_display_name %>
  description: Minimal example solution demonstrating the <% .provider_name %> provider plugin.
  category: examples
  tags:
    - example
    - <% .provider_name %>

bundle:
  plugins:
    - name: <% .provider_name %>
      kind: provider
      version: ">=0.1.0"

spec:
<%- if or $hasFrom $hasTransform $hasValidation %>
  resolvers:
    exampleValue:
      description: Exercise <% .provider_name %> during resolver evaluation
      resolve:
        with:
<%- if $hasFrom %>
          - provider: <% .provider_name %>
            inputs:
              value: "hello"
<%- else %>
          - provider: static
            inputs:
              value: "hello"
<%- end %>
<%- if $hasTransform %>
      transform:
        with:
          - provider: <% .provider_name %>
            inputs:
              value:
<%- if $hasFrom %>
                expr: "string(__self.result)"
<%- else %>
                expr: "__self"
<%- end %>
<%- end %>
<%- if $hasValidation %>
      validate:
        with:
          - provider: <% .provider_name %>
            inputs:
              value:
<%- if or $hasFrom $hasTransform %>
                expr: "string(__self.result)"
<%- else %>
                expr: "__self"
<%- end %>
<%- end %>
<%- end %>

  workflow:
    actions:
<%- if $hasAction %>
      run-example:
        description: Exercise <% .provider_name %> as a workflow action
        provider: <% .provider_name %>
        inputs:
          value: "hello"

      report:
        description: Report the workflow action result
        dependsOn:
          - run-example
        provider: message
        inputs:
          type: success
          message:
            expr: '"<% .provider_name %> action completed: " + string(__actions["run-example"].results.data)'
<%- else if or $hasFrom $hasTransform $hasValidation %>
      report:
        description: Report the resolved value from <% .provider_name %>
        provider: message
        inputs:
          type: success
          message:
<%- if or $hasFrom $hasTransform %>
            expr: '"<% .provider_name %> resolved: " + string(_.exampleValue.result)'
<%- else %>
            expr: '"<% .provider_name %> resolved: " + string(_.exampleValue)'
<%- end %>
<%- else %>
      report:
        description: Confirm the <% .provider_name %> plugin is registered
        provider: message
        inputs:
          type: success
          message: "<% .provider_name %> plugin is declared and ready."
<%- end %>
<%- end -%>
