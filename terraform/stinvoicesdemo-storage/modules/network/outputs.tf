output "private_endpoint_subnet_id" {
  description = "Subnet id in which to place the private endpoint for the storage account."
  value       = azurerm_subnet.private_endpoint.id
}
