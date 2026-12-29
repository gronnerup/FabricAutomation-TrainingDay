# The platform for one environment, Azure and Fabric in one plan:
# resource group (new or existing) -> Fabric capacity -> workspace.
#
#   terraform plan -var-file=env/dev.tfvars
#
# Same code for every environment. Only the variables file and the state file differ.

terraform {
  required_version = ">= 1.8, < 2.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.81"
    }
    fabric = {
      source  = "microsoft/fabric"
      version = "~> 1.16"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.14"
    }
  }

  # No backend block on purpose: run.sh picks local or remote state per environment.
}

# Credentials come from the environment: `az login` locally, OIDC in the pipelines.
provider "azurerm" {
  features {}

  # The pipeline identity usually may not register resource providers. Register
  # Microsoft.Fabric once by hand instead (scripts/bootstrap-azure.sh does it).
  resource_provider_registrations = "none"
}

provider "fabric" {}

locals {
  resource_group_name = coalesce(var.resource_group_name, "rg-${var.prefix}-${var.environment}")
  capacity_name       = coalesce(var.capacity_name, "fc${replace(var.prefix, "-", "")}${var.environment}")
}

# ---------------------------------------------------------------------------
# Azure: the ground Fabric stands on
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "this" {
  count    = var.create_resource_group ? 1 : 0
  name     = local.resource_group_name
  location = var.location
  tags     = local.tags
}

# Many organisations hand you an empty resource group and no right to create one.
data "azurerm_resource_group" "existing" {
  count = var.create_resource_group ? 0 : 1
  name  = local.resource_group_name
}

resource "azurerm_fabric_capacity" "this" {
  name                = local.capacity_name
  resource_group_name = var.create_resource_group ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name
  location            = var.location

  administration_members = var.capacity_admins

  sku {
    name = var.capacity_sku
    tier = "Fabric"
  }

  tags = local.tags

  lifecycle {
    precondition {
      condition     = length(var.capacity_admins) > 0
      error_message = "Set capacity_admins (CAPACITY_ADMINS in the pipelines): your UPN and the pipeline identity's object id."
    }
  }
}

# A new capacity takes a moment to appear in the Fabric API. Without the pause, the
# workspace's capacity lookup fails on the first apply and works on the second.
resource "time_sleep" "capacity_visible_in_fabric" {
  create_duration = "60s"
  depends_on      = [azurerm_fabric_capacity.this]
}

# ---------------------------------------------------------------------------
# Fabric: the workspace the medallion is deployed into
# ---------------------------------------------------------------------------

module "workspace" {
  source = "../modules/workspace"

  name           = "${var.prefix}-${var.environment}"
  description    = "Fabric Automation training day: ${var.environment}. Managed by Terraform (platform)."
  capacity_name  = azurerm_fabric_capacity.this.name
  admin_group_id = var.workspace_admin_group_id

  depends_on = [time_sleep.capacity_visible_in_fabric]
}

locals {
  tags = {
    workload    = "fabric-automation-training-day"
    environment = var.environment
  }
}
