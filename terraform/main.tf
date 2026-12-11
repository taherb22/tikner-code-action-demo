terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "demo" {
  name     = "rg-tikner-demo"
  location = "westeurope"
  tags = {
    env   = "dev"
    owner = "platform"
  }
}
