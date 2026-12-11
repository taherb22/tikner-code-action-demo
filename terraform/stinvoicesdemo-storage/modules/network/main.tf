locals {
  tags = {
    env   = var.environment
    owner = "platform"
  }
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-invoices-${var.environment}"
  location            = var.region
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]

  tags = local.tags
}

resource "azurerm_subnet" "pe" {
  name                 = "snet-pe-invoices-${var.environment}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.pe_subnet_prefix]

  # Disabled so the private endpoint NIC can be placed in this subnet.
  private_endpoint_network_policies = "Disabled"
}

resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = var.resource_group_name

  tags = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                 = "pdnslink-blob-${var.environment}"
  private_dns_zone_id  = azurerm_private_dns_zone.blob.id
  virtual_network_id   = azurerm_virtual_network.this.id
  registration_enabled = false

  tags = local.tags
}
