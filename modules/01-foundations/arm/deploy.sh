#!/usr/bin/env bash
# Deploys the ARM template: a resource group (new or existing) and a Fabric capacity.
# Called by both pipelines, and runnable locally after `az login`.
#
#   ./deploy.sh what-if | deploy | delete
#
# Inputs (environment variables):
#   PREFIX                 required, e.g. "pg". Names: rg-<prefix> and fc<prefix without hyphens>
#   LOCATION               default northeurope
#   CREATE_RESOURCE_GROUP  true | false (default true)
#   RESOURCE_GROUP_NAME    optional, overrides rg-<prefix>
#   CAPACITY_SKU           default F2
#   CAPACITY_ADMINS        required, comma separated: user UPNs and/or service principal object IDs
#
# Credentials (optional locally): AZURE_TENANT_ID, AZURE_CLIENT_ID, AZURE_CLIENT_SECRET, AZURE_SUBSCRIPTION_ID

set -euo pipefail

action="${1:-what-if}"
cd "$(dirname "$0")"

prefix="${PREFIX:?Set PREFIX, for example your initials}"
location="${LOCATION:-northeurope}"
create_rg="${CREATE_RESOURCE_GROUP:-true}"
rg="${RESOURCE_GROUP_NAME:-rg-${prefix}}"
capacity="fc${prefix//-/}"
sku="${CAPACITY_SKU:-F2}"
if [[ "$action" != "delete" ]]; then
  admins_csv="${CAPACITY_ADMINS:?Set CAPACITY_ADMINS: your UPN and the service principal object id, comma separated}"
else
  admins_csv="${CAPACITY_ADMINS:-}"
fi

# "a@b.com, 1234" -> ["a@b.com","1234"]
admins_json="[$(echo "$admins_csv" | tr ',' '\n' | sed 's/^ *//;s/ *$//' | { grep -v '^$' || true; } | sed 's/.*/"&"/' | paste -sd, -)]"

if [[ -n "${AZURE_CLIENT_ID:-}" ]]; then
  az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" --output none
fi
if [[ -n "${AZURE_SUBSCRIPTION_ID:-}" ]]; then
  az account set --subscription "$AZURE_SUBSCRIPTION_ID"
fi

echo "Subscription:    $(az account show --query name -o tsv)"
echo "Resource group:  $rg (create: $create_rg)"
echo "Capacity:        $capacity ($sku, $location)"
echo "Admins:          $admins_json"

params=(
  resourceGroupName="$rg"
  createResourceGroup="$create_rg"
  location="$location"
  capacityName="$capacity"
  capacitySku="$sku"
  capacityAdmins="$admins_json"
)

case "$action" in
  what-if)
    az deployment sub what-if --name "fabric-foundations-${prefix}" --location "$location" \
      --template-file azuredeploy.json --parameters "${params[@]}"
    ;;
  deploy)
    az deployment sub create --name "fabric-foundations-${prefix}" --location "$location" \
      --template-file azuredeploy.json --parameters "${params[@]}" \
      --query properties.outputs --output json
    ;;
  delete)
    # ARM has no destroy. Delete the capacity, and the resource group only if we created it.
    if [[ "$create_rg" == "true" ]]; then
      az group delete --name "$rg" --yes
    else
      az resource delete --resource-group "$rg" --resource-type Microsoft.Fabric/capacities --name "$capacity"
    fi
    ;;
  *)
    echo "Usage: $0 what-if|deploy|delete" >&2; exit 2 ;;
esac
