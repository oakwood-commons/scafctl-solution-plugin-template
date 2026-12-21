package <% .pkg_name %>

import (
	"context"
	"testing"

	sdkprovider "github.com/oakwood-commons/scafctl-plugin-sdk/provider"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestGetProviders(t *testing.T) {
	p := &Plugin{}
	providers, err := p.GetProviders(context.Background())
	require.NoError(t, err)
	assert.Equal(t, []string{ProviderName}, providers)
}

func TestGetProviderDescriptor(t *testing.T) {
	p := &Plugin{}

	t.Run("known provider", func(t *testing.T) {
		desc, err := p.GetProviderDescriptor(context.Background(), ProviderName)
		require.NoError(t, err)
		assert.Equal(t, ProviderName, desc.Name)
		assert.NotEmpty(t, desc.Description)
		assert.NotNil(t, desc.Schema)
		assert.NotEmpty(t, desc.Capabilities)
		assert.NotNil(t, desc.OutputSchemas, "OutputSchemas must be present")
		for _, cap := range desc.Capabilities {
			assert.Contains(t, desc.OutputSchemas, cap, "OutputSchemas must include capability %s", cap)
		}
		require.NoError(t, sdkprovider.ValidateDescriptor(desc), "descriptor must pass SDK validation")
	})

	t.Run("unknown provider", func(t *testing.T) {
		_, err := p.GetProviderDescriptor(context.Background(), "unknown")
		assert.Error(t, err)
		assert.Contains(t, err.Error(), "unknown provider")
	})
}

func TestExecuteProvider(t *testing.T) {
	p := &Plugin{}

	tests := []struct {
		name    string
		input   map[string]any
		want    string
		wantErr bool
	}{
		{
			name:  "basic input",
			input: map[string]any{"value": "hello"},
			want:  "hello",
		},
		{
			name:  "empty input",
			input: map[string]any{},
			want:  "",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			out, err := p.ExecuteProvider(context.Background(), ProviderName, tt.input)
			if tt.wantErr {
				assert.Error(t, err)
				return
			}
			require.NoError(t, err)
			data, ok := out.Data.(map[string]any)
			require.True(t, ok, "expected Data to be map[string]any")
			assert.Equal(t, tt.want, data["result"])
<%- $needsSuccess := false -%>
<%- $needsValidation := false -%>
<%- $needsAuth := false -%>
<%- range .capability_consts -%>
  <%- if or (eq . "sdkprovider.CapabilityAction") (eq . "sdkprovider.CapabilityState") (eq . "sdkprovider.CapabilityKubeconfig") -%><%- $needsSuccess = true -%><%- end -%>
  <%- if eq . "sdkprovider.CapabilityValidation" -%><%- $needsValidation = true -%><%- end -%>
  <%- if eq . "sdkprovider.CapabilityAuthentication" -%><%- $needsAuth = true -%><%- end -%>
<%- end -%>
<%- if $needsSuccess %>
			successVal, hasSuccess := data["success"].(bool)
			require.True(t, hasSuccess, "expected success to be bool")
			assert.True(t, successVal)
			assert.Equal(t, tt.want, data["data"])
<%- end -%>
<%- if $needsValidation %>
			validVal, hasValid := data["valid"].(bool)
			require.True(t, hasValid, "expected valid to be bool")
			assert.True(t, validVal)
			errorsVal, hasErrors := data["errors"].([]any)
			require.True(t, hasErrors, "expected errors to be []any")
			assert.Empty(t, errorsVal)
<%- end -%>
<%- if $needsAuth %>
			authVal, hasAuth := data["authenticated"].(bool)
			require.True(t, hasAuth, "expected authenticated to be bool")
			assert.False(t, authVal)
			tokenVal, hasToken := data["token"].(string)
			require.True(t, hasToken, "expected token to be string")
			assert.Empty(t, tokenVal)
<%- end %>
		})
	}
}

func TestExecuteProvider_UnknownProvider(t *testing.T) {
	p := &Plugin{}
	_, err := p.ExecuteProvider(context.Background(), "unknown", nil)
	assert.Error(t, err)
}

func TestDescribeWhatIf(t *testing.T) {
	p := &Plugin{}

	t.Run("with value", func(t *testing.T) {
		desc, err := p.DescribeWhatIf(context.Background(), ProviderName, map[string]any{"value": "test"})
		require.NoError(t, err)
		assert.Contains(t, desc, "test")
	})

	t.Run("empty value", func(t *testing.T) {
		desc, err := p.DescribeWhatIf(context.Background(), ProviderName, map[string]any{})
		require.NoError(t, err)
		assert.NotEmpty(t, desc)
	})
}

func BenchmarkExecuteProvider(b *testing.B) {
	p := &Plugin{}
	input := map[string]any{"value": "bench"}
	ctx := context.Background()

	b.ReportAllocs()
	b.ResetTimer()

	for b.Loop() {
		_, _ = p.ExecuteProvider(ctx, ProviderName, input)
	}
}
