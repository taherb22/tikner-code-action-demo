provider "azurerm" {
  features {}
}

module "network" {
  source              = "./modules/network"
  region              = "westeurope"
  environment         = "dev"
  address_space       = "10.0.0.0/16"
  pe_subnet_prefix    = "10.0.1.0/24"
  resource_group_name = "rg-tikner-demo"
}

module "storage" {
  source               = "./modules/storage"
  region               = "westeurope"
  environment          = "dev"
  storage_account_name = "stinvoicesdemo"
  resource_group_name  = "rg-tikner-demo"
  pe_subnet_id         = module.network.pe_subnet_id
  private_dns_zone_id  = module.network.private_dns_zone_id
  vnet_id              = module.network.vnet_id
}
