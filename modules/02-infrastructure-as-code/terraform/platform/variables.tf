variable "prefix" {
  description = "Short name that keeps your resources apart, for example your initials: 'pg'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "Use 2-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "dev, tst or prd. Set by env/<environment>.tfvars."
  type        = string

  validation {
    condition     = contains(["dev", "tst", "prd"], var.environment)
    error_message = "environment must be dev, tst or prd."
  }
}

variable "location" {
  description = "Azure region for the resource group and the capacity."
  type        = string
  default     = "northeurope"
}

variable "create_resource_group" {
  description = "true: create the resource group. false: deploy into an existing, empty one."
  type        = bool
  default     = true
}

variable "resource_group_name" {
  description = "Resource group name. Defaults to rg-<prefix>-<environment>."
  type        = string
  default     = null
}

variable "capacity_name" {
  description = "Capacity name. Defaults to fc<prefix without hyphens><environment>, e.g. fcpgdev."
  type        = string
  default     = null
}

variable "capacity_sku" {
  description = "Fabric SKU."
  type        = string
  default     = "F2"
}

variable "capacity_admins" {
  description = "Capacity administrators: a UPN for a user, an object ID for a service principal. Include the identity that runs Terraform, or it cannot assign the workspace to the capacity."
  type        = list(string)
  default     = []
}

variable "workspace_admins" {
  description = "Users and groups that become Admin on the workspace, e.g. [{ id = \"<object id>\", type = \"User\" }]."
  type = list(object({
    id   = string
    type = string
  }))
  default = []

  validation {
    condition     = alltrue([for a in var.workspace_admins : contains(["User", "Group"], a.type)])
    error_message = "type must be User or Group."
  }
}
