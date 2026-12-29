# Workspaces only, on a capacity that already exists: one made by the Bicep pipeline, a
# Fabric trial, or one an admin gave you. No Azure provider, so no Azure subscription needed.
#
#   terraform plan -var-file=env/dev.tfvars
#
# Same code for every environment. Only the variables file and the state file differ.

terraform {
  required_version = ">= 1.8, < 2.0"

  required_providers {
    fabric = {
      source  = "microsoft/fabric"
      version = "~> 1.16"
    }
  }

  # No backend block on purpose: run.sh picks local or remote state per environment.
}

# Credentials come from the environment: `az login` locally, OIDC in the pipelines.
provider "fabric" {}

module "workspace" {
  source = "../modules/workspace"

  name           = "${var.prefix}-${var.environment}"
  description    = "Fabric Automation training day: ${var.environment}. Managed by Terraform (workspaces)."
  capacity_name  = coalesce(var.capacity_name, "fc${replace(var.prefix, "-", "")}${var.environment}")
  admin_group_id = var.workspace_admin_group_id
}
