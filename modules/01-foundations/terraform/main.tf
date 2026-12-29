locals {
  prefix_alnum        = replace(var.prefix, "-", "")
  resource_group_name = coalesce(var.resource_group_name, "rg-${var.prefix}")
  capacity_name       = coalesce(var.capacity_name, "fc${local.prefix_alnum}")

  # The resource group only matters when we create the capacity ourselves.
  new_resource_group      = var.create_capacity && var.create_resource_group
  existing_resource_group = var.create_capacity && !var.create_resource_group
}

# ---------------------------------------------------------------------------
# Azure: the ground Fabric stands on
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "this" {
  count    = local.new_resource_group ? 1 : 0
  name     = local.resource_group_name
  location = var.location
  tags     = var.tags
}

data "azurerm_resource_group" "this" {
  count = local.existing_resource_group ? 1 : 0
  name  = local.resource_group_name
}

locals {
  resource_group = local.new_resource_group ? azurerm_resource_group.this[0] : (
    local.existing_resource_group ? data.azurerm_resource_group.this[0] : null
  )
}

resource "azurerm_fabric_capacity" "this" {
  count               = var.create_capacity ? 1 : 0
  name                = local.capacity_name
  resource_group_name = local.resource_group.name
  location            = var.location

  administration_members = var.capacity_admins

  sku {
    name = var.capacity_sku
    tier = "Fabric"
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = length(var.capacity_admins) > 0
      error_message = "Set capacity_admins (CAPACITY_ADMINS in the pipelines): your UPN and the service principal's object id."
    }
  }
}

# A new capacity takes a moment to show up in the Fabric API. Without the pause the
# lookup below fails on the first apply and works on the second, which is a bad demo.
resource "time_sleep" "capacity_visible_in_fabric" {
  count           = var.create_capacity ? 1 : 0
  create_duration = "60s"
  depends_on      = [azurerm_fabric_capacity.this]
}

# ---------------------------------------------------------------------------
# Fabric: the workspaces the medallion pipelines fill
# ---------------------------------------------------------------------------

# Fabric has its own capacity id, which is not the Azure resource id. Look it up by name.
data "fabric_capacity" "this" {
  display_name = local.capacity_name
  depends_on   = [time_sleep.capacity_visible_in_fabric]
}

resource "fabric_workspace" "this" {
  for_each = toset(var.environments)

  display_name = "${var.prefix}-${each.key}"
  description  = "Fabric Automation training day: ${each.key} workspace. Managed by Terraform."
  capacity_id  = data.fabric_capacity.this.id

  # Gives the workspace its own Entra identity, for trusted access to storage later on.
  identity = {
    type = "SystemAssigned"
  }
}

resource "fabric_workspace_role_assignment" "admins" {
  for_each = var.workspace_admin_group_id == null ? {} : fabric_workspace.this

  workspace_id = each.value.id
  role         = "Admin"
  principal = {
    id   = var.workspace_admin_group_id
    type = "Group"
  }
}
