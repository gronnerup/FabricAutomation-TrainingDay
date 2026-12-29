#!/usr/bin/env bash
# Runs Terraform for the foundations: plan, apply or destroy.
#
# The GitHub workflow and the Azure DevOps pipeline both call this script, and so can you.
# Pipelines stay thin: they map their own secrets and inputs to the environment variables
# below and hand over. The logic lives here, once.
#
#   ./run.sh plan | apply | destroy
#
# Credentials (optional locally, where `az login` works too):
#   AZURE_TENANT_ID, AZURE_CLIENT_ID, AZURE_CLIENT_SECRET, AZURE_SUBSCRIPTION_ID
#
# Remote state (optional, the pipelines set these; without them state stays local):
#   TFSTATE_RESOURCE_GROUP, TFSTATE_STORAGE_ACCOUNT, TFSTATE_CONTAINER (default: tfstate)
#
# Inputs: terraform.tfvars locally, TF_VAR_<name> in pipelines.

set -euo pipefail

action="${1:-plan}"
cd "$(dirname "$0")"

case "$action" in
  plan | apply | destroy) ;;
  *) echo "Usage: $0 plan|apply|destroy" >&2; exit 2 ;;
esac

# One service principal, three names for it. azurerm reads ARM_*, the Fabric provider FABRIC_*.
if [[ -n "${AZURE_CLIENT_ID:-}" ]]; then
  export ARM_TENANT_ID="$AZURE_TENANT_ID" ARM_CLIENT_ID="$AZURE_CLIENT_ID" ARM_CLIENT_SECRET="$AZURE_CLIENT_SECRET"
  export FABRIC_TENANT_ID="$AZURE_TENANT_ID" FABRIC_CLIENT_ID="$AZURE_CLIENT_ID" FABRIC_CLIENT_SECRET="$AZURE_CLIENT_SECRET"
fi
if [[ -n "${AZURE_SUBSCRIPTION_ID:-}" ]]; then
  export ARM_SUBSCRIPTION_ID="$AZURE_SUBSCRIPTION_ID"
fi

init_args=(-input=false)
if [[ -n "${TFSTATE_STORAGE_ACCOUNT:-}" ]]; then
  prefix="${TF_VAR_prefix:?TF_VAR_prefix is required for remote state, it names the state file}"
  # Written at run time and ignored by git, so a local run never needs a storage account.
  printf 'terraform {\n  backend "azurerm" {}\n}\n' > backend_pipeline.tf
  init_args+=(
    -backend-config="resource_group_name=${TFSTATE_RESOURCE_GROUP:?}"
    -backend-config="storage_account_name=${TFSTATE_STORAGE_ACCOUNT}"
    -backend-config="container_name=${TFSTATE_CONTAINER:-tfstate}"
    -backend-config="key=${prefix}-foundations.tfstate"
    -backend-config="use_azuread_auth=true"
  )
  echo "State: ${TFSTATE_STORAGE_ACCOUNT}/${TFSTATE_CONTAINER:-tfstate}/${prefix}-foundations.tfstate"
else
  echo "State: local (terraform.tfstate in this folder)"
fi

terraform init "${init_args[@]}"
terraform validate

case "$action" in
  plan)    terraform plan -input=false ;;
  apply)   terraform plan -input=false -out=tfplan && terraform apply -input=false tfplan ;;
  destroy) terraform destroy -input=false -auto-approve ;;
esac

if [[ "$action" == "apply" ]]; then
  terraform output
fi
