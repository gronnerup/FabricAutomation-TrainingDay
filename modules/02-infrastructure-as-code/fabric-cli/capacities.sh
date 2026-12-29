#!/usr/bin/env bash
# Pauses or resumes the training day's capacities with the Fabric CLI. A paused capacity
# costs nothing, and its workspaces come back when you resume it.
#
#   ./capacities.sh <status|pause|resume>
#
# Only capacities tagged workload=fabric-automation-training-day are touched: the tag both
# Terraform and Bicep put on everything they create. Any other capacity in the subscription
# is left alone.
#
# Inputs (environment variables):
#   AZURE_SUBSCRIPTION_ID  required: where to look
#   PREFIX                 optional: only capacities named fc<prefix without hyphens>*.
#                          "fabfeb" matches both fcfabfebtfdev and fcfabfebbicepdev.
#
# Signs in through scripts/fab-login.sh: your session locally, OIDC in pipelines. The
# identity needs Contributor (or the capacity's admin role) to pause and resume.

set -euo pipefail

action="${1:-status}"
[[ "$action" =~ ^(status|pause|resume)$ ]] || { echo "Usage: $0 <status|pause|resume>" >&2; exit 2; }
subscription="${AZURE_SUBSCRIPTION_ID:?Set AZURE_SUBSCRIPTION_ID}"
prefix="${PREFIX:-}"
name_prefix="fc${prefix//-/}"
tag="fabric-automation-training-day"

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../../../scripts/fab-login.sh
source "$here/../../../scripts/fab-login.sh"
fab_login

# Pausing is an Azure operation: the CLI needs to know which subscription to work in.
fab config set default_az_subscription_id "$subscription" > /dev/null

# List the capacities through Azure Resource Manager, which knows their resource group,
# tags and state. `fab api -A azure` calls management.azure.com with the CLI's sign-in.
response="$(fab api -A azure "subscriptions/${subscription}/providers/Microsoft.Fabric/capacities" \
  -P "api-version=2023-11-01" -q text --output_format json)"
capacities="$(jq -c --arg tag "$tag" --arg prefix "$name_prefix" '
  .result.data[0].value // error("Could not list capacities: \(.result.data[0])")
  | .[]
  | select(.tags.workload == $tag and (.name | startswith($prefix)))
  | {name, state: .properties.state, sku: .sku.name, rg: (.id | split("/")[4])}' <<< "$response")"

if [[ -z "$capacities" ]]; then
  echo "No training day capacities found (name prefix: ${name_prefix})."
  exit 0
fi

printf '%-28s %-6s %-10s %s\n' CAPACITY SKU STATE "RESOURCE GROUP"
while read -r capacity; do
  name="$(jq -r .name <<< "$capacity")" state="$(jq -r .state <<< "$capacity")"
  sku="$(jq -r .sku <<< "$capacity")" rg="$(jq -r .rg <<< "$capacity")"
  printf '%-28s %-6s %-10s %s\n' "$name" "$sku" "$state" "$rg"

  # Tell the CLI where the capacity lives, so it doesn't have to search for it.
  case "$action:$state" in
    pause:Active)
      fab config set default_az_resource_group "$rg" > /dev/null
      fab stop ".capacities/${name}.Capacity" -f
      echo "   paused" ;;
    resume:Paused)
      fab config set default_az_resource_group "$rg" > /dev/null
      fab start ".capacities/${name}.Capacity" -f
      echo "   resumed" ;;
    pause:* | resume:*)
      echo "   nothing to do" ;;
  esac
done <<< "$capacities"
