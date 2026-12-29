#!/usr/bin/env bash
# One-time Azure preparation, run by YOU (not the pipeline) with `az login` as someone who
# can register resource providers and assign roles on the subscription (Owner, or
# Contributor + User Access Administrator).
#
#   APP_CLIENT_ID=<client id> TFSTATE_STORAGE_ACCOUNT=<globally unique name> ./scripts/bootstrap-azure.sh
#
# It does three things, all safe to repeat:
#   1. registers the Microsoft.Fabric resource provider on the subscription
#   2. creates a storage account for Terraform state (only the pipelines need it)
#   3. gives the pipeline identity Contributor on the subscription and blob access to the state
#
# The pipeline identity is an app registration that signs in with federated credentials
# (scripts/add-federated-credential.sh), not a secret.
#
# Inputs:
#   APP_CLIENT_ID            required. The app registration's Application (client) ID. The script
#                            looks up the service principal's object ID, which is the one role
#                            assignments need (not the object ID on the App registrations page).
#   TFSTATE_STORAGE_ACCOUNT  required. 3-24 lowercase letters and digits, unique across Azure
#   TFSTATE_RESOURCE_GROUP   default rg-fabric-tfstate
#   LOCATION                 default northeurope
#   SKIP_SUBSCRIPTION_ROLE   set to true if someone else grants the SPN its subscription role

set -euo pipefail

app="${APP_CLIENT_ID:-${SPN_OBJECT_ID:-}}"
[[ -n "$app" ]] || { echo "Set APP_CLIENT_ID to the app registration's Application (client) ID" >&2; exit 2; }
# Accepts the client ID or the service principal's object ID and resolves the latter.
if ! spn="$(az ad sp show --id "$app" --query id -o tsv 2>/dev/null)"; then
  echo "No service principal found for '$app'." >&2
  echo "Use the Application (client) ID from App registrations > your app > Overview." >&2
  exit 1
fi
sa="${TFSTATE_STORAGE_ACCOUNT:?Set TFSTATE_STORAGE_ACCOUNT}"
rg="${TFSTATE_RESOURCE_GROUP:-rg-fabric-tfstate}"
location="${LOCATION:-northeurope}"
sub="$(az account show --query id -o tsv)"

echo "Subscription: $(az account show --query name -o tsv) ($sub)"
echo "Pipeline identity: service principal $spn"

echo "== 1/3 Registering Microsoft.Fabric"
az provider register --namespace Microsoft.Fabric --wait

echo "== 2/3 Terraform state: $sa in $rg"
az group create --name "$rg" --location "$location" --output none
if ! az storage account show --name "$sa" --resource-group "$rg" --output none 2>/dev/null; then
  az storage account create --name "$sa" --resource-group "$rg" --location "$location" \
    --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false --output none
fi
sa_id="$(az storage account show --name "$sa" --resource-group "$rg" --query id -o tsv)"
# Account key, not --auth-mode login: an Owner has no blob data role by default.
key="$(az storage account keys list --account-name "$sa" --resource-group "$rg" --query '[0].value' -o tsv)"
az storage container create --name tfstate --account-name "$sa" --account-key "$key" --output none

echo "== 3/3 Role assignments for the pipeline identity"
assign() { # role scope
  if [[ -z "$(az role assignment list --assignee "$spn" --role "$1" --scope "$2" --query '[0].id' -o tsv)" ]]; then
    az role assignment create --assignee-object-id "$spn" --assignee-principal-type ServicePrincipal \
      --role "$1" --scope "$2" --output none
  fi
  echo "   $1 on $2"
}
assign "Storage Blob Data Contributor" "$sa_id"
if [[ "${SKIP_SUBSCRIPTION_ROLE:-false}" != "true" ]]; then
  assign "Contributor" "/subscriptions/$sub"
fi

cat <<EOF

Done. Put these in your pipeline settings (GitHub variables / ADO variable group):
  TFSTATE_RESOURCE_GROUP  = $rg
  TFSTATE_STORAGE_ACCOUNT = $sa
  TFSTATE_CONTAINER       = tfstate
EOF
