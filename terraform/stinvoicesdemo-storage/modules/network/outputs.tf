output "pe_subnet_id" {
  description = "Subnet id to attach the private endpoint for the storage account."
  value       = azurerm_subnet.pe.id
}

output "private_dns_zone_id" {
  description = "Private DNS zone id for blob storage, used in the private endpoint DNS zone group."
  value       = azurerm_private_dns_zone.blob.id
}

output "vnet_id" {
  description = "VNet id needed to link the private DNS zone to the virtual network."
  value       = azurerm_virtual_network.this.id
}
