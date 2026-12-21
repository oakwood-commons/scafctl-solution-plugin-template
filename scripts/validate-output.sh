#!/usr/bin/env bash
set -euo pipefail

# Packages plugin-template into an isolated local catalog, scaffolds plugins
# from an out-of-tree working directory (verifying bundled templates/static),
# then validates the generated Go project, actions.yaml CI gate, local plugin
# packaging, and examples/solution.yaml.
# Supports VALIDATE_PLUGIN_TYPE=provider|auth-handler (runs both when unset).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
VALIDATE_BASE="${REPO_ROOT}/.tmp-validate"
mkdir -p "${VALIDATE_BASE}"
RUN_DIR="$(mktemp -d "${VALIDATE_BASE}/run.XXXXXX")"
SOLUTION_XDG_DATA="${RUN_DIR}/xdg-data-solution"
mkdir -p "${SOLUTION_XDG_DATA}"

cleanup() {
  rm -rf "${RUN_DIR}"
  rmdir "${VALIDATE_BASE}" 2>/dev/null || true
}
trap cleanup EXIT

echo "=== Packaging plugin-template@0.0.0-validate into isolated catalog ==="
XDG_DATA_HOME="${SOLUTION_XDG_DATA}" scafctl package solution \
  -f "${REPO_ROOT}/scafctl/solution.yaml" \
  --name plugin-template \
  --version 0.0.0-validate \
  --no-cache \
  --no-vendor \
  --skip-lint \
  --skip-tests \
  --force

validate_variant() {
  local plugin_type="$1"
  local name="$2"
  local artifact_name="$3"
  local capabilities="${4:-}"
  local module="github.com/test/${name}"
  local project_dir="${RUN_DIR}/${name}"
  local xdg_data="${RUN_DIR}/xdg-data-${name}"
  local xdg_cache="${RUN_DIR}/xdg-cache-${name}"
  local goos goarch goexe

  echo "=== Validating ${plugin_type} plugin output (${name}) from packaged catalog ==="
  echo "  Output dir: ${project_dir}"

  local args=(
    -r "name=${name}"
    -r "module=${module}"
    -r "description=Validation test ${plugin_type} plugin"
    -r "plugin_type=${plugin_type}"
    -r "create_repo=false"
    -r "repo_visibility=public"
  )

  if [ -n "${capabilities}" ]; then
    args+=(-r "capabilities=${capabilities}")
  fi

  # Run from RUN_DIR (not REPO_ROOT) without -f to verify catalog-bundled execution.
  (
    cd "${RUN_DIR}"
    XDG_DATA_HOME="${SOLUTION_XDG_DATA}" scafctl run solution \
      --catalog local \
      plugin-template@0.0.0-validate \
      "${args[@]}"
  )

  (
    cd "${project_dir}"

    echo ""
    echo "  Running go mod tidy..."
    go mod tidy

    echo "  Validating actions.yaml..."
    scafctl validate -f actions.yaml

    echo "  Running scafctl run action ci..."
    scafctl run action ci

    goos="$(go env GOOS)"
    goarch="$(go env GOARCH)"
    goexe="$(go env GOEXE)"
    mkdir -p "${xdg_data}" "${xdg_cache}"

    echo "  Building local plugin (${artifact_name}, kind=${plugin_type}) into isolated catalog..."
    XDG_DATA_HOME="${xdg_data}" XDG_CACHE_HOME="${xdg_cache}" scafctl build plugin \
      --force \
      --name "${artifact_name}" \
      --kind "${plugin_type}" \
      --version "99.0.0" \
      --platform "${goos}/${goarch}=dist/${name}${goexe}"

    echo "  Validating examples/solution.yaml..."
    XDG_DATA_HOME="${xdg_data}" XDG_CACHE_HOME="${xdg_cache}" scafctl validate -f examples/solution.yaml

    if [ "${plugin_type}" = "provider" ]; then
      echo "  Running examples/solution.yaml..."
      XDG_DATA_HOME="${xdg_data}" XDG_CACHE_HOME="${xdg_cache}" scafctl run solution -f examples/solution.yaml
    fi
  )

  echo ""
  echo "=== ${plugin_type} (${name}) validated cleanly ==="
}

PLUGIN_TYPE="${VALIDATE_PLUGIN_TYPE:-}"

if [ -z "${PLUGIN_TYPE}" ] || [ "${PLUGIN_TYPE}" = "provider" ]; then
  validate_variant "provider" "scafctl-plugin-validate-provider" "validate-provider" "from,transform,action,validation,state,kubeconfig"
  validate_variant "provider" "scafctl-plugin-validate-from" "validate-from" "from,transform,validation"
  validate_variant "provider" "scafctl-plugin-validate-state" "validate-state" "state,kubeconfig"
fi

if [ -z "${PLUGIN_TYPE}" ] || [ "${PLUGIN_TYPE}" = "auth-handler" ]; then
  validate_variant "auth-handler" "scafctl-plugin-auth-validate" "validate"
fi

if [ -n "${PLUGIN_TYPE}" ] && [ "${PLUGIN_TYPE}" != "provider" ] && [ "${PLUGIN_TYPE}" != "auth-handler" ]; then
  echo "error: unsupported VALIDATE_PLUGIN_TYPE '${PLUGIN_TYPE}' (expected 'provider' or 'auth-handler')" >&2
  exit 1
fi
