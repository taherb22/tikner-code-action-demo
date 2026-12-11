locals {
  tags = {
    environment = var.environment
    owner       = var.owner
  }
}

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-invoices-${var.environment}"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_address_space]

  tags = local.tags
}

resource "azurerm_subnet" "private_endpoint" {
  name                 = "snet-pe-invoices-${var.environment}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnet_address_prefix]

  # Private-endpoint network policies must be disabled (or set to "Disabled")
  # so that NSG and UDR rules are not evaluated for traffic to private endpoints.
  private_endpoint_network_policies = "Disabled"
}
