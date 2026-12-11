provider "azurerm" {
  features {}
}

module "network" {
  source                = "./modules/network"
  region                = "westeurope"
  vnet_address_space    = "10.0.0.0/16"
  subnet_address_prefix = "10.0.1.0/24"
  environment           = "dev"
  owner                 = "platform"
  resource_group_name   = "rg-tikner-demo"
}

module "storage" {
  source                     = "./modules/storage"
  region                     = "westeurope"
  storage_account_name       = "stinvoicesdemo"
  environment                = "dev"
  owner                      = "platform"
  resource_group_name        = "rg-tikner-demo"
  private_endpoint_subnet_id = module.network.private_endpoint_subnet_id
}
