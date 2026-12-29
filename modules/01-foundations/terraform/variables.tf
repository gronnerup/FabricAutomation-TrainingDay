variable "prefix" {
  description = "Short name that makes your resources unique, for example your initials: 'pg' or 'fabfeb-pg'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "Use 2-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "location" {
  description = "Azure region for the resource group and the capacity."
  type        = string
  default     = "northeurope"
}

# ---------------------------------------------------------------------------
# Azure: resource group and capacity
# ---------------------------------------------------------------------------

variable "create_capacity" {
  description = "true: create a Fabric capacity in Azure. false: use an existing capacity (one made by the ARM pipeline, a trial, or one an admin gave you)."
  type        = bool
  default     = true
}

variable "create_resource_group" {
  description = "true: create the resource group. false: deploy into an existing, empty resource group. Only used when create_capacity is true."
  type        = bool
  default     = true
}

variable "resource_group_name" {
  description = "Resource group name. Defaults to rg-<prefix>."
  type        = string
  default     = null
}

variable "capacity_name" {
  description = "Capacity name. Defaults to fc<prefix without hyphens>. When create_capacity is false this must match the capacity's display name in Fabric."
  type        = string
  default     = null
}

variable "capacity_sku" {
  description = "Fabric SKU. F2 is plenty for the workshop."
  type        = string
  default     = "F2"
}

variable "capacity_admins" {
  description = "Capacity administrators: a UPN for a user, an object ID for a service principal. Include the service principal that runs Terraform, or it cannot assign workspaces to the capacity."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Fabric: workspaces
# ---------------------------------------------------------------------------

variable "environments" {
  description = "One workspace is created per environment: <prefix>-<environment>."
  type        = list(string)
  default     = ["dev", "test"]
}

variable "workspace_admin_group_id" {
  description = "Optional object ID of an Entra group that gets the Admin role on every workspace."
  type        = string
  default     = null
}

variable "fabric_use_cli" {
  description = "Authenticate the Fabric provider with your `az login` session instead of a service principal. Handy locally."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags for the Azure resources."
  type        = map(string)
  default = {
    workload = "fabric-automation-training-day"
  }
}
