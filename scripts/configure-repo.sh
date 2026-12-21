#!/usr/bin/env bash
set -euo pipefail

# Configures the GitHub repository to match scafctl conventions.
# Prerequisites: gh CLI authenticated with admin permissions.
# Usage: bash scripts/configure-repo.sh [owner/repo]

FULL="${1:-${FULL:-oakwood-commons/scafctl-solution-plugin-template}}"
OWNER="${FULL%%/*}"

if [ "${FULL}" = "oakwood-commons/scafctl-solution-plugin-template" ]; then
  REQUIRED_CHECKS_JSON='[
    { "context": "lint-and-test" },
    { "context": "validate-output (provider)" },
    { "context": "validate-output (auth-handler)" }
  ]'
else
  REQUIRED_CHECKS_JSON='[
    { "context": "CI / DCO" },
    { "context": "CI / Lint" },
    { "context": "CI / Test" },
    { "context": "CI / Validate" }
  ]'
fi

reconcile_ruleset() {
  local name="$1"
  local payload="$2"
  local existing_id

  existing_id="$(gh api "repos/${FULL}/rulesets?includes_parents=false" --jq "[.[] | select(.name == \"${name}\" and .source_type == \"Repository\") | .id][0] // empty")"
  if [ -n "${existing_id}" ]; then
    echo "  Updating ruleset '${name}' (id=${existing_id})..."
    printf '%s\n' "${payload}" | gh api -X PUT "repos/${FULL}/rulesets/${existing_id}" --input - >/dev/null
  else
    echo "  Creating ruleset '${name}'..."
    printf '%s\n' "${payload}" | gh api -X POST "repos/${FULL}/rulesets" --input - >/dev/null
  fi
}

echo "Configuring ${FULL}..."

# ── Repo Settings ─────────────────────────────────────────────────────────────
echo "  Setting merge strategy and branch cleanup..."
gh repo edit "$FULL" \
  --delete-branch-on-merge \
  --enable-squash-merge \
  --enable-auto-merge \
  --enable-issues

# Disable merge commit and rebase merge (no --disable flags in gh CLI)
echo "  Disabling merge commit and rebase merge..."
gh api -X PATCH "repos/${FULL}" \
  -f allow_merge_commit=false \
  -f allow_rebase_merge=false \
  -f has_projects=false \
  -f has_wiki=false

# ── Web commit sign-off requirement ──────────────────────────────────────────
echo "  Requiring web commit sign-off..."
gh api -X PATCH "repos/${FULL}" \
  -f web_commit_signoff_required=true

# ── Branch & Tag Rulesets ─────────────────────────────────────────────────────
if [ "${OWNER}" = "oakwood-commons" ] && [ "${FULL}" != "oakwood-commons/scafctl-solution-plugin-template" ]; then
  echo "  Skipping per-repo rulesets for ${FULL} (managed by oakwood-commons org-config)."
else
  BRANCH_RULESET_PAYLOAD="$(cat <<EOF
{
  "name": "main branch protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": { "include": ["refs/heads/main"], "exclude": [] }
  },
  "rules": [
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": true,
        "required_status_checks": ${REQUIRED_CHECKS_JSON}
      }
    },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 1,
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false,
        "require_last_push_approval": true,
        "required_review_thread_resolution": false
      }
    },
    { "type": "required_linear_history" },
    { "type": "required_signatures" },
    { "type": "non_fast_forward" }
  ]
}
EOF
)"
  reconcile_ruleset "main branch protection" "${BRANCH_RULESET_PAYLOAD}"

  TAG_RULESET_PAYLOAD='{
  "name": "version tag protection",
  "target": "tag",
  "enforcement": "active",
  "conditions": {
    "ref_name": { "include": ["refs/tags/v*"], "exclude": [] }
  },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" }
  ]
}'
  reconcile_ruleset "version tag protection" "${TAG_RULESET_PAYLOAD}"
fi

# ── Security Features ─────────────────────────────────────────────────────────
echo "  Enabling vulnerability alerts..."
gh api -X PUT "repos/${FULL}/vulnerability-alerts" 2>/dev/null || true

echo "  Enabling automated security fixes..."
gh api -X PUT "repos/${FULL}/automated-security-fixes" 2>/dev/null || true

# ── Copilot Autofix / Code Scanning / CodeQL Default Setup ────────────────────
echo "  Enabling advanced security and secret scanning..."
gh api -X PATCH "repos/${FULL}" \
  --input - <<'EOF' 2>/dev/null || echo "  (code scanning may require manual enablement)"
{
  "security_and_analysis": {
    "advanced_security": { "status": "enabled" },
    "secret_scanning": { "status": "enabled" },
    "secret_scanning_push_protection": { "status": "enabled" }
  }
}
EOF

echo "  Enabling CodeQL Default Setup..."
gh api -X PATCH "repos/${FULL}/code-scanning/default-setup" \
  --input - <<'EOF' 2>/dev/null || echo "  (CodeQL Default Setup may require manual enablement)"
{
  "state": "configured",
  "query_suite": "default"
}
EOF

# ── Labels ────────────────────────────────────────────────────────────────────
echo "  Creating labels..."
for label in "bug" "enhancement" "documentation" "security" "breaking-change" "template"; do
  gh label create "$label" --repo "$FULL" --force 2>/dev/null || true
done

echo ""
echo "Repository configured successfully."
