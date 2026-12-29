variable "prefix" {
  description = "Short name that keeps your resources apart, for example your initials: 'pg'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "Use 2-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "dev, test or prod. Set by env/<environment>.tfvars."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "capacity_name" {
  description = "Display name of an existing capacity, as Fabric shows it (a trial looks like 'Trial-20270101T120000Z-...'). Defaults to fc<prefix without hyphens><environment>, the name the Bicep route gives it."
  type        = string
  default     = null
}

variable "workspace_admin_group_id" {
  description = "Optional object ID of an Entra group that becomes Admin on the workspace."
  type        = string
  default     = null
}
