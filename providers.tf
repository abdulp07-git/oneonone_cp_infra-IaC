terraform {
   required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=4.34.0"
    }
  }
    backend "azurerm" {
      resource_group_name  = "jc-commonResources-tf"
      storage_account_name = "jcstatefiles1"
      container_name       = "jcdevstate"
      key                  = "terraform.tfstate"
  }
}

provider "azurerm" {
    features {}
}