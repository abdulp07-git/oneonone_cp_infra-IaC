terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.15.0"  # Locking to your current version to avoid conflicts
    }
  }
}

provider "azurerm" {
  features {}  # Add this block
  subscription_id = "fadc0c41-ad76-4df0-8560-a4e844567514"
}