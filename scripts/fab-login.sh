#!/usr/bin/env bash
# Signs the Fabric CLI in. Sourced by the scripts that use `fab`.
#
#   Locally:      nothing to do. Run `fab auth login` once and your session is used.
#   GitHub:       set AZURE_CLIENT_ID and AZURE_TENANT_ID, and give the job
#                 `permissions: id-token: write`. The OIDC token is fetched here.
#   Azure DevOps: set AZURE_CLIENT_ID, AZURE_TENANT_ID and AZURE_FEDERATED_TOKEN
#                 (the idToken AzureCLI@2 exposes with addSpnToEnvironment).
#
# Either way it is a federated token: there is no secret to store, leak or rotate.

fab_login() {
  if [[ -z "${AZURE_CLIENT_ID:-}" ]]; then
    echo "Fabric CLI: using your existing session (fab auth login)"
    return 0
  fi

  local token="${AZURE_FEDERATED_TOKEN:-}"
  if [[ -z "$token" && -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ]]; then
    # GitHub Actions: ask the runner for an OIDC token meant for Entra ID.
    token="$(curl -fsSL -H "Authorization: bearer ${ACTIONS_ID_TOKEN_REQUEST_TOKEN}" \
      "${ACTIONS_ID_TOKEN_REQUEST_URL}&audience=api://AzureADTokenExchange" | jq -r .value)"
  fi
  if [[ -z "$token" ]]; then
    echo "AZURE_CLIENT_ID is set but there is no federated token. On GitHub, add 'permissions: id-token: write'." >&2
    return 1
  fi

  # Build agents have no keyring. Let the CLI fall back to an encrypted file.
  fab config set encryption_fallback_enabled true > /dev/null
  fab auth login -u "$AZURE_CLIENT_ID" --tenant "${AZURE_TENANT_ID:?}" --federated-token "$token"
}
