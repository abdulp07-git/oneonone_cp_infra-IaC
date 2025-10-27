terraform {
   required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.34.0"
    }
     azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.4.0"
    }
    local = { 
      source = "hashicorp/local" 
      version = "~> 2.5"   
      }
  }
    backend "azurerm" {
  }
}

provider "azurerm" {
    features {}

}