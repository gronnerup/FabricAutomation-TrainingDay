# One Fabric workspace on a capacity, with its own identity and, optionally, an admin group.
# Both roots use this module: platform/ (which creates the capacity first) and workspaces/
# (which uses a capacity that already exists).

terraform {
  required_providers {
    fabric = {
      source = "microsoft/fabric"
    }
  }
}

variable "name" {
  description = "Workspace display name."
  type        = string
}

variable "description" {
  description = "Workspace description."
  type        = string
  default     = "Managed by Terraform."
}

variable "capacity_name" {
  description = "Display name of the capacity in Fabric."
  type        = string
}

variable "admin_group_id" {
  description = "Optional object ID of an Entra group that gets the Admin role."
  type        = string
  default     = null
}

# A workspace needs the capacity's Fabric id, which is not its Azure resource id.
# Look it up by name.
data "fabric_capacity" "this" {
  display_name = var.capacity_name
}

resource "fabric_workspace" "this" {
  display_name = var.name
  description  = var.description
  capacity_id  = data.fabric_capacity.this.id

  # The workspace gets its own Entra identity, for trusted access to storage later on.
  identity = {
    type = "SystemAssigned"
  }
}

resource "fabric_workspace_role_assignment" "admins" {
  count = var.admin_group_id == null ? 0 : 1

  workspace_id = fabric_workspace.this.id
  role         = "Admin"
  principal = {
    id   = var.admin_group_id
    type = "Group"
  }
}

output "id" {
  value = fabric_workspace.this.id
}

output "name" {
  value = fabric_workspace.this.display_name
}

output "capacity_id" {
  description = "The capacity id in Fabric (not the Azure resource id)."
  value       = data.fabric_capacity.this.id
}
