#!/usr/bin/env bash
# Deploys main.bicep for one environment: a resource group (new or existing) and a capacity.
#
#   ./deploy.sh <what-if|deploy|delete> <dev|test|prod>
#
# Signs in with whatever `az` is signed in as: you after `az login`, or the pipeline
# identity after OIDC sign-in (azure/login on GitHub, AzureCLI@2 on Azure DevOps).
#
# Inputs (environment variables):
#   PREFIX                 required, e.g. "pg": names become rg-pg-dev and fcpgdev
#   CAPACITY_ADMINS        required for what-if/deploy: comma separated UPNs and/or object ids
#   LOCATION               default northeurope
#   CREATE_RESOURCE_GROUP  true | false (default true)
#   RESOURCE_GROUP_NAME    optional, overrides rg-<prefix>-<environment>
#   CAPACITY_SKU           default F2

set -euo pipefail

usage() { echo "Usage: $0 <what-if|deploy|delete> <dev|test|prod>" >&2; exit 2; }
[[ $# -eq 2 ]] || usage
action="$1" environment="$2"
[[ "$action" =~ ^(what-if|deploy|delete)$ ]] || usage
[[ "$environment" =~ ^(dev|test|prod)$ ]] || usage

cd "$(dirname "$0")"

prefix="${PREFIX:?Set PREFIX, for example your initials}"
location="${LOCATION:-northeurope}"
create_rg="${CREATE_RESOURCE_GROUP:-true}"
rg="${RESOURCE_GROUP_NAME:-rg-${prefix}-${environment}}"
capacity="fc${prefix//-/}${environment}"
deployment="fabric-platform-${prefix}-${environment}"

echo "Subscription:   $(az account show --query name -o tsv)"
echo "Resource group: $rg (create: $create_rg)"
echo "Capacity:       $capacity"

if [[ "$action" == "delete" ]]; then
  # Bicep has no destroy. Delete what we made: the whole group if we created it,
  # otherwise only the capacity.
  if [[ "$create_rg" == "true" ]]; then
    az group delete --name "$rg" --yes
  else
    az resource delete --resource-group "$rg" --resource-type Microsoft.Fabric/capacities --name "$capacity"
  fi
  exit 0
fi

admins_csv="${CAPACITY_ADMINS:?Set CAPACITY_ADMINS: your UPN and the pipeline identity object id, comma separated}"
# "a@b.com, 1234" -> ["a@b.com","1234"]
admins_json="$(jq -R -c 'split(",") | map(gsub("^ +| +$"; "")) | map(select(length > 0))' <<< "$admins_csv")"

params=(
  prefix="$prefix"
  environment="$environment"
  location="$location"
  createResourceGroup="$create_rg"
  resourceGroupName="$rg"
  capacitySku="${CAPACITY_SKU:-F2}"
  capacityAdmins="$admins_json"
)

if [[ "$action" == "what-if" ]]; then
  az deployment sub what-if --name "$deployment" --location "$location" \
    --template-file main.bicep --parameters "${params[@]}"
else
  az deployment sub create --name "$deployment" --location "$location" \
    --template-file main.bicep --parameters "${params[@]}" \
    --query properties.outputs --output json
fi
