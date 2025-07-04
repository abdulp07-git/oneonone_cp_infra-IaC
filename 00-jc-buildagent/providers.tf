terraform {
   required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.34.0"
    }
  }
    backend "azurerm" {
      resource_group_name  = "infrastructure"
      storage_account_name = "infrastorag12"
      container_name       = "tfstate"
      key                  = "buildagent.tfstate"
  }
}

provider "azurerm" {
    features {}
}