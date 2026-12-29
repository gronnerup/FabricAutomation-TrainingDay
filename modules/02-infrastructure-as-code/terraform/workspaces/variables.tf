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

variable "capacity_name" {
  description = "Display name of an existing capacity, as Fabric shows it (a trial looks like 'Trial-20270101T120000Z-...'). Defaults to fc<prefix without hyphens><environment>, the name the Bicep route gives it."
  type        = string
  default     = null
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
