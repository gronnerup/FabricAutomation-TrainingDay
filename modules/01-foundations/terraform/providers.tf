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

  # No backend block on purpose. Run locally and the state stays in this folder.
  # The pipelines add an azurerm backend at init time, see run.sh.
}

# Authenticates from ARM_TENANT_ID / ARM_CLIENT_ID / ARM_CLIENT_SECRET / ARM_SUBSCRIPTION_ID,
# or from `az login` when those are not set.
provider "azurerm" {
  features {}

  # The service principal usually is not allowed to register resource providers on the
  # subscription. Register Microsoft.Fabric once by hand instead (see the prerequisites).
  resource_provider_registrations = "none"
}

# Authenticates from FABRIC_TENANT_ID / FABRIC_CLIENT_ID / FABRIC_CLIENT_SECRET,
# or from `az login` when use_cli is true.
provider "fabric" {
  use_cli = var.fabric_use_cli
}
