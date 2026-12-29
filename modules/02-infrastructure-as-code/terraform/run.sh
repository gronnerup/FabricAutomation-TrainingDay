#!/usr/bin/env bash
# Runs Terraform for one root and one environment: same code, separate state.
#
#   ./run.sh <platform|workspaces> <plan|apply|destroy> <dev|test|prod>
#
#   platform     Azure resource group + capacity + Fabric workspace, in one plan
#   workspaces   only the Fabric workspace, on a capacity that already exists
#
# The GitHub workflow and the Azure DevOps pipeline both call this script, and so can you.
#
# Credentials
#   Locally: nothing to set. `az login` (or `az login --allow-no-subscriptions` for the
#   workspaces root) and both providers use your session.
#   Pipelines: ARM_USE_OIDC / FABRIC_USE_OIDC plus client and tenant id. No secrets.
#
# Inputs
#   terraform.tfvars in the root folder (locally) or TF_VAR_<name> (pipelines),
#   plus env/<environment>.tfvars for what differs per environment.
#
# State
#   Local:  <root>/state/<prefix>-<environment>.tfstate
#   Remote: set TFSTATE_RESOURCE_GROUP, TFSTATE_STORAGE_ACCOUNT, TFSTATE_CONTAINER (default tfstate)
#           key: <prefix>-<environment>-<root>.tfstate

set -euo pipefail

usage() { echo "Usage: $0 <platform|workspaces> <plan|apply|destroy> <dev|test|prod>" >&2; exit 2; }
[[ $# -eq 3 ]] || usage
root="$1" action="$2" environment="$3"
[[ "$root" =~ ^(platform|workspaces)$ ]] || usage
[[ "$action" =~ ^(plan|apply|destroy)$ ]] || usage
[[ "$environment" =~ ^(dev|test|prod)$ ]] || usage

cd "$(dirname "$0")/$root"

# The prefix names the state file, so we need it before Terraform reads its variables.
prefix="${TF_VAR_prefix:-$(sed -n 's/^prefix *= *"\([^"]*\)".*/\1/p' terraform.tfvars 2>/dev/null || true)}"
[[ -n "$prefix" ]] || { echo "Set prefix in $root/terraform.tfvars or TF_VAR_prefix" >&2; exit 2; }

# Locally, both providers use your az login. Pipelines set the OIDC variables instead.
if [[ -z "${FABRIC_USE_OIDC:-}${FABRIC_CLIENT_ID:-}" ]]; then
  export FABRIC_USE_CLI=true
fi
if [[ "$root" == "platform" && -z "${ARM_SUBSCRIPTION_ID:-}" ]]; then
  ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
  export ARM_SUBSCRIPTION_ID
fi

# Backend: written at run time and ignored by git. -reconfigure because every
# environment has its own state.
if [[ -n "${TFSTATE_STORAGE_ACCOUNT:-}" ]]; then
  key="${prefix}-${environment}-${root}.tfstate"
  printf 'terraform {\n  backend "azurerm" {}\n}\n' > backend_override.tf
  backend_args=(
    -backend-config="resource_group_name=${TFSTATE_RESOURCE_GROUP:?}"
    -backend-config="storage_account_name=${TFSTATE_STORAGE_ACCOUNT}"
    -backend-config="container_name=${TFSTATE_CONTAINER:-tfstate}"
    -backend-config="key=${key}"
    -backend-config="use_azuread_auth=true"
  )
  echo "State: ${TFSTATE_STORAGE_ACCOUNT}/${TFSTATE_CONTAINER:-tfstate}/${key}"
else
  path="state/${prefix}-${environment}.tfstate"
  mkdir -p state
  printf 'terraform {\n  backend "local" {}\n}\n' > backend_override.tf
  backend_args=(-backend-config="path=${path}")
  echo "State: $root/$path (local)"
fi

terraform init -input=false -reconfigure "${backend_args[@]}"
terraform validate

var_file="env/${environment}.tfvars"
case "$action" in
  plan)    terraform plan -input=false -var-file="$var_file" ;;
  apply)   terraform plan -input=false -var-file="$var_file" -out=tfplan
           terraform apply -input=false tfplan
           terraform output ;;
  destroy) terraform destroy -input=false -auto-approve -var-file="$var_file" ;;
esac
